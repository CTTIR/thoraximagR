"""Inventory and independently measure the four open chest datasets.

Usage: python validation/inventory_raw.py --source /srv/lfs/Radiology_DICOM
       --scratch /encrypted/session/raw --output validation/results
Requires numpy, nibabel and Pillow. Never writes to the source archives.
Extraction verifies ZIP CRCs; SHA-256 identifies every input archive.
The output contains dataset case IDs and measurements, never image pixels.
"""
import argparse
import csv
import hashlib
import json
import pathlib
import zipfile
import inspect
from concurrent.futures import ProcessPoolExecutor
import numpy as np
import nibabel as nib
from PIL import Image


def write_csv(path, rows):
    keys = list(dict.fromkeys(k for r in rows for k in r))
    with open(path, "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=keys)
        w.writeheader()
        w.writerows(rows)


def geometry(im):
    unit = im.header.get_xyzt_units()[0]
    factor = {"unknown": 1, "mm": 1, "meter": 1000, "micron": .001}[unit]
    affine = im.affine.copy()
    affine[:3] *= factor
    return affine, abs(np.linalg.det(affine[:3, :3])) / 1000, unit


def measure(task):
    dataset, ident, image, archive, target, scratch = task
    checkpoint = scratch / "python-checkpoints" / (dataset + "-" + ident + ".json")
    fingerprint = hashlib.sha256(inspect.getsource(measure).encode()).hexdigest()
    if checkpoint.exists():
        previous = json.loads(checkpoint.read_text())
        if previous.get("fingerprint") == fingerprint and not previous["errors"]:
            return previous
    records, errors = [], []
    entry = dict(dataset=dataset, id=ident, image=str(image), archive=archive.name)
    try:
        im = nib.load(image)
        aff, voxel_ml, units = geometry(im)
        data = np.asarray(im.dataobj)
        base = dict(dataset=dataset, id=ident, voxel_ml=voxel_ml,
                    spatial_units=units, dimensions="x".join(map(str, im.shape)),
                    n_voxels=data.size, finite_voxels=int(np.isfinite(data).sum()),
                    hu_min=float(np.nanmin(data)), hu_max=float(np.nanmax(data)))
        if dataset == "effusion":
            mask = target / "labelsTr" / (ident + ".nii.gz")
            entry["mask"] = str(mask)
            mi = nib.load(mask); md = np.asarray(mi.dataobj)
            maff, mv, _ = geometry(mi)
            base["grid_matches"] = im.shape == mi.shape and np.allclose(aff, maff, atol=1e-5, rtol=0)
            for label in (1, 2, 3):
                base[f"label_{label}_ml"] = int((md == label).sum()) * mv
            lung = data[md == 1]
            for name, lo, hi in [("hyper", -np.inf, -900), ("normal", -900, -500),
                                ("poor", -500, -100), ("non", -100, 100.000001)]:
                base[name + "_ml"] = int(((lung >= lo) & (lung < hi)).sum()) * mv
            base["lung_mean_hu"] = float(lung.mean()) if lung.size else np.nan
            base["unknown_labels"] = ";".join(map(str, np.setdiff1d(np.unique(md), [0, 1, 2, 3])))
            records.append(base)
        elif dataset == "anatomy":
            entry["masks"] = str(image.parent / "segmentations")
            for mask in sorted((image.parent / "segmentations").glob("*.nii.gz")):
                mi = nib.load(mask); md = np.asarray(mi.dataobj)
                maff, mv, _ = geometry(mi)
                count = int(np.count_nonzero(md))
                records.append(dict(base, structure=mask.name.removesuffix(".nii.gz"),
                    mask_voxels=count, mask_ml=count * mv,
                    grid_matches=im.shape == mi.shape and np.allclose(aff, maff, atol=1e-5, rtol=0),
                    mask_binary=bool(np.issubdtype(md.dtype, np.integer) and md.min() >= 0 and md.max() <= 1)))
        elif dataset == "ptx498":
            number = image.name.split(".")[0]
            mask = image.parent / (number + ".5.mask.nii.gz")
            png = image.parent / (number + ".2.mask.png")
            entry["mask"] = str(mask)
            mi = nib.load(mask); md = np.asarray(mi.dataobj).squeeze()
            pd = np.asarray(Image.open(png))
            if pd.ndim == 3: pd = pd[:, :, 0]
            base.update(site=image.parent.name, mask_pixels=int((md != 0).sum()),
                        png_mask_pixels=int((pd != 0).sum()),
                        mask_fraction=float((md != 0).mean()), mask_dimensions=str(md.shape),
                        png_dimensions=str(pd.shape))
            alternatives = [(np.rot90(pd, k) != 0) for k in range(4)]
            alternatives += [np.fliplr(v) for v in alternatives]
            base["png_nifti_equivalent"] = any(v.shape == md.shape and np.array_equal(v, md != 0) for v in alternatives)
            records.append(base)
        else:
            records.append(base)
        entry["status"] = "ok"
    except Exception as e:
        entry["status"] = "error"
        errors.append(dict(dataset=dataset, id=ident, error=str(e)))
    result = dict(entry=entry, records=records, errors=errors, fingerprint=fingerprint)
    checkpoint.write_text(json.dumps(result, allow_nan=True))
    return result


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--source", required=True)
    p.add_argument("--scratch", required=True)
    p.add_argument("--output", required=True)
    p.add_argument("--workers", type=int, default=4, choices=range(1, 9))
    a = p.parse_args()
    source, scratch, out = map(pathlib.Path, (a.source, a.scratch, a.output))
    scratch.mkdir(parents=True, exist_ok=True)
    out.mkdir(parents=True, exist_ok=True)
    (scratch / "python-checkpoints").mkdir(exist_ok=True)
    patterns = [("effusion", "EXT_Wasserthal2026*"),
                ("anatomy", "EXT_Wasserthal2023*"),
                ("chestpath", "EXT_Jesionowski*"), ("ptx498", "EXT_Wang*")]
    archives, cases, reference, failures, excluded = [], [], [], [], []
    for dataset, pattern in patterns:
        for folder in sorted(source.glob(pattern)):
            for archive in sorted(folder.glob("*.zip")):
                print("Extracting", archive.name, flush=True)
                digest = hashlib.sha256()
                with archive.open("rb") as f:
                    for block in iter(lambda: f.read(8 * 1024 * 1024), b""):
                        digest.update(block)
                target = scratch / dataset / archive.stem
                target.mkdir(parents=True, exist_ok=True)
                verified = target / ".verified-sha256"
                with zipfile.ZipFile(archive) as z:
                    for m in z.infolist():
                        path = pathlib.PurePosixPath(m.filename)
                        if "__MACOSX" in path.parts or path.name.startswith("._") or path.name == ".DS_Store":
                            excluded.append(dict(archive=archive.name, member=m.filename, reason="macOS metadata; not an image"))
                        if path.is_absolute() or ".." in path.parts or "\\" in m.filename:
                            raise ValueError("Unsafe ZIP member: " + m.filename)
                        if not verified.exists() or verified.read_text() != digest.hexdigest():
                            z.extract(m, target)
                    archives.append(dict(dataset=dataset, archive=archive.name,
                        sha256=digest.hexdigest(), bytes=archive.stat().st_size,
                        files=sum(not m.is_dir() for m in z.infolist()),
                        unpacked_bytes=sum(m.file_size for m in z.infolist()), crc="passed"))
                verified.write_text(digest.hexdigest())
                if dataset == "effusion":
                    images = sorted(target.glob("imagesTr/*.nii.gz"))
                elif dataset == "anatomy":
                    images = sorted(target.glob("*/ct.nii.gz"))
                elif dataset == "chestpath":
                    images = sorted(x for x in target.rglob("*.nii.gz")
                                    if "__MACOSX" not in x.parts and not x.name.startswith("._"))
                else:
                    images = sorted(target.glob("*/*.4.img.nii.gz"))
                tasks = []
                for image in images:
                    ident = (image.parent.name if dataset == "anatomy" else
                             image.name.removesuffix("_0000.nii.gz") if dataset == "effusion" else
                             image.name.removesuffix(".nii.gz") if dataset == "chestpath" else
                             image.parent.name + "-" + image.name.split(".")[0])
                    tasks.append((dataset, ident, image, archive, target, scratch))
                with ProcessPoolExecutor(max_workers=a.workers) as pool:
                    for result in pool.map(measure, tasks):
                        cases.append(result["entry"])
                        reference.extend(result["records"])
                        failures.extend(result["errors"])
                        print("Measured", dataset, result["entry"]["id"], len(cases), flush=True)
                write_csv(out / "raw-archives.csv", archives)
                write_csv(scratch / "cases.csv", cases)
                write_csv(out / "independent-reference.csv", reference)
                write_csv(out / "raw-case-status.csv", [{k:v for k,v in c.items() if k not in ("image", "mask", "masks")} for c in cases])
                (out / "raw-errors.json").write_text(json.dumps(failures, indent=2))
                write_csv(out / "excluded-archive-members.csv", excluded)
    print("Complete", len(cases), "cases; errors", len(failures), flush=True)
    if failures: raise SystemExit(1)


if __name__ == "__main__":
    main()
