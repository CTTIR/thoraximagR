// Render the prepared Plotly scenes with a separate headless browser.
// Install Playwright and Chromium for this development-only figure workflow.
const { chromium } = require(process.env.PLAYWRIGHT_LIBRARY || 'playwright');
const path = require('path');
const fs = require('fs');
(async () => {
  const work = process.env.THORAXIMAGR_RENDER_WORK;
  if (!work) throw new Error('Set THORAXIMAGR_RENDER_WORK');
  const browser = await chromium.launch({headless:true,
    ...(process.env.CHROMIUM_PATH ? {executablePath:process.env.CHROMIUM_PATH} : {}),
    args:['--use-angle=swiftshader','--enable-unsafe-swiftshader']});
  try {
    for (const name of ['skeleton','organs','posterior']) {
      const page = await browser.newPage({viewport:{width:800,height:1000},deviceScaleFactor:2});
      const errors = [];
      page.on('pageerror', e => errors.push(e.message));
      await page.goto('file://' + path.join(work, name + '.html'));
      await page.waitForFunction(() => document.querySelector('.js-plotly-plot')?._fullLayout?.scene?._scene?.glplot);
      await page.evaluate(async () => {
        const p = document.querySelector('.js-plotly-plot');
        await Plotly.restyle(p, {flatshading:false, "lighting.ambient":0.3, "lighting.diffuse":0.85, "lighting.specular":0.15, "lighting.facenormalsepsilon":0, "lighting.vertexnormalsepsilon":0});
        await Plotly.relayout(p, {width:800,height:1000,autosize:false, "scene.camera.projection.type":"perspective"});
        await new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve)));
      });
      const image = await page.evaluate(() => Plotly.toImage(document.querySelector('.js-plotly-plot'),
        {format:'png',width:800,height:1000,scale:2}));
      if (errors.length) throw new Error(errors.join('\n'));
      fs.writeFileSync(path.join('man','figures','anatomy-'+name+'.png'), Buffer.from(image.split(',')[1],'base64'));
      await page.close();
      console.log('Rendered',name);
    }
  } finally { await browser.close(); }
})().catch(error => {console.error(error);process.exit(1)});
