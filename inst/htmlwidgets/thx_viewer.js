/* Linked native-plane inspection and exact voxel-surface rendering. */
HTMLWidgets.widget({
  name: "thx_viewer", type: "output",
  factory: function(el) {
    "use strict";
    var state = null;
    function node(tag, text, cls, parent) {
      var n = document.createElement(tag);
      if (text !== null && text !== undefined) n.textContent = text;
      if (cls) n.className = cls;
      if (parent) parent.appendChild(n);
      return n;
    }
    function dot(a, b) { return a[0]*b[0]+a[1]*b[1]+a[2]*b[2]; }
    function cross(a, b) { return [a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]]; }
    function sub(a, b) { return [a[0]-b[0],a[1]-b[1],a[2]-b[2]]; }
    function norm(a) { return Math.sqrt(dot(a,a)); }
    function mul(a, b) { return a.map(function(v) { return v*b; }); }
    function clamp(x, lo, hi) { return Math.min(hi, Math.max(lo,x)); }
    function decode(x) {
      var b = atob(x.replace(/\s/g,"")), a = new Uint16Array(b.length/2);
      for (var i=0;i<a.length;i++) a[i]=b.charCodeAt(2*i) | (b.charCodeAt(2*i+1)<<8);
      return a;
    }
    function rgb(hex) { return [1,3,5].map(function(i) { return parseInt(hex.slice(i,i+2),16); }); }
    function index(p) { return p[0]+state.x.dims[0]*(p[1]+state.x.dims[1]*p[2]); }
    function range(parent, name, min, max, step, value, callback) {
      var label=node("label",null,null,parent), text=node("span",name,null,label);
      var input=node("input",null,null,label); input.type="range";
      input.min=min; input.max=max; input.step=step; input.value=value;
      input.setAttribute("aria-label",name);
      var out=node("output",value,null,label);
      input.addEventListener("input",function() { out.textContent=input.value; callback(Number(input.value)); });
      return { input:input, output:out, set:function(v) { input.value=v;out.textContent=v; } };
    }
    function prepareCanvas(canvas) {
      var ratio=Math.min(2,window.devicePixelRatio || 1), w=canvas.clientWidth || 320, h=canvas.clientHeight || 230;
      canvas.width=Math.round(w*ratio);canvas.height=Math.round(h*ratio);
      var ctx=canvas.getContext("2d");
      if (!ctx) throw new Error("Canvas drawing is unavailable. Use the static preview and table above.");
      ctx.setTransform(ratio,0,0,ratio,0,0);ctx.fillStyle="#070e18";ctx.fillRect(0,0,w,h);
      return { ctx:ctx,w:w,h:h };
    }
    function drawPlane(panel) {
      var s=state,x=s.x,axis=panel.axis,axes=[0,1,2].filter(function(a) { return a!==axis; });
      var u=axes[0],v=axes[1],nu=x.dims[u],nv=x.dims[v],off=document.createElement("canvas");
      off.width=nu;off.height=nv;var oc=off.getContext("2d"),im=oc.createImageData(nu,nv);
      var p=s.position.slice(),low=s.level-s.width/2;
      for(var j=0;j<nv;j++) for(var i=0;i<nu;i++) {
        p[u]=i;p[v]=j;var ix=index(p),q=s.intensity[ix],dst=4*(i+nu*j),grey=0;
        if(q!==65535) grey=Math.round(255*clamp((x.intensity_min+q*x.intensity_step-low)/s.width,0,1));
        var col=s.classes[s.labels[ix]],a=(col && col.visible)?s.alpha:0;
        for(var c=0;c<3;c++) im.data[dst+c]=Math.round(grey*(1-a)+(a?col.rgb[c]*a:0));
        im.data[dst+3]=255;
      }
      oc.putImageData(im,0,0);
      var cv=prepareCanvas(panel.canvas),ctx=cv.ctx;
      var au=[x.affine[0][u],x.affine[1][u],x.affine[2][u]],av=[x.affine[0][v],x.affine[1][v],x.affine[2][v]];
      var du=norm(au),skew=dot(au,av)/du,dv=Math.sqrt(Math.max(0,dot(av,av)-skew*skew));
      var xmin=Math.min(0,nv*skew),xmax=nu*du+Math.max(0,nv*skew),ymax=nv*dv;
      var scale=Math.min((cv.w-42)/(xmax-xmin),(cv.h-38)/ymax);
      var left=(cv.w-scale*(xmax-xmin))/2,top=(cv.h-scale*ymax)/2;
      var ox=left+scale*xmax,oy=top+scale*ymax;
      ctx.save();ctx.transform(-scale*du,0,-scale*skew,-scale*dv,ox,oy);
      ctx.imageSmoothingEnabled=false;ctx.drawImage(off,0,0);ctx.restore();
      function point(a,b) { return [ox-scale*(a*du+b*skew),oy-scale*b*dv]; }
      var lines=[[point(s.position[u]+.5,0),point(s.position[u]+.5,nv)],
                 [point(0,s.position[v]+.5),point(nu,s.position[v]+.5)]];
      ctx.strokeStyle="#ffe082";ctx.lineWidth=1;
      lines.forEach(function(line) {ctx.beginPath();ctx.moveTo(line[0][0],line[0][1]);ctx.lineTo(line[1][0],line[1][1]);ctx.stroke();});
      var letters=axis===2?["R","L","A","P"]:axis===1?["R","L","S","I"]:["A","P","S","I"];
      ctx.fillStyle="#ffe082";ctx.font="bold 12px system-ui";ctx.textAlign="center";
      ctx.fillText(letters[0],12,cv.h/2);ctx.fillText(letters[1],cv.w-12,cv.h/2);
      ctx.fillText(letters[2],cv.w/2,13);ctx.fillText(letters[3],cv.w/2,cv.h-5);
      panel.mapping={ ox:ox,oy:oy,scale:scale,du:du,dv:dv,skew:skew,u:u,v:v };
    }
    function camera() {
      var a=state.azimuth*Math.PI/180,e=state.elevation*Math.PI/180;
      return { right:[-Math.sin(a),Math.cos(a),0],up:[-Math.sin(e)*Math.cos(a),-Math.sin(e)*Math.sin(a),Math.cos(e)],
               view:[Math.cos(e)*Math.cos(a),Math.cos(e)*Math.sin(a),Math.sin(e)] };
    }
    function drawMesh() {
      var s=state,cv=prepareCanvas(s.meshCanvas),ctx=cv.ctx,cam=camera(),verts=s.vertices;
      if(!verts.length) {ctx.fillStyle="#dce7f5";ctx.fillText("No foreground voxels",20,40);return;}
      var projected=verts.map(function(p) {return [dot(p,cam.right),dot(p,cam.up),dot(p,cam.view)];});
      var lo=[Infinity,Infinity],hi=[-Infinity,-Infinity];
      projected.forEach(function(p) {for(var i=0;i<2;i++){lo[i]=Math.min(lo[i],p[i]);hi[i]=Math.max(hi[i],p[i]);}});
      var scale=Math.min((cv.w-60)/Math.max(1,hi[0]-lo[0]),(cv.h-50)/Math.max(1,hi[1]-lo[1]));
      var mx=(lo[0]+hi[0])/2,my=(lo[1]+hi[1])/2;
      var light=mul(cam.view.map(function(v,i){return v+cam.up[i];}),1/Math.sqrt(2));
      var faces=s.faces.filter(function(f) {return s.classes[f.label].visible && dot(f.normal,cam.view)>0;});
      faces.sort(function(a,b) {return dot(a.centre,cam.view)-dot(b.centre,cam.view);});
      faces.forEach(function(f) {
        var colour=s.classes[f.label].rgb,shade=.48+.52*Math.max(0,dot(f.normal,light));
        ctx.fillStyle="rgb("+colour.map(function(v){return Math.round(v*shade);}).join(",")+")";
        ctx.beginPath();f.indices.forEach(function(ix,i){var p=projected[ix],px=cv.w/2+(p[0]-mx)*scale,py=cv.h/2-(p[1]-my)*scale;if(i===0)ctx.moveTo(px,py);else ctx.lineTo(px,py);});
        ctx.closePath();ctx.fill();
      });
      var world=s.x.affine.slice(0,3).map(function(r){return r[3]+r[0]*s.position[0]+r[1]*s.position[1]+r[2]*s.position[2];});
      var hx=cv.w/2+(dot(world,cam.right)-mx)*scale,hy=cv.h/2-(dot(world,cam.up)-my)*scale;
      if(hx>10 && hx<cv.w-10 && hy>10 && hy<cv.h-20) {
        ctx.strokeStyle="#ffe082";ctx.lineWidth=1.5;ctx.beginPath();ctx.moveTo(hx-6,hy);ctx.lineTo(hx+6,hy);ctx.moveTo(hx,hy-6);ctx.lineTo(hx,hy+6);ctx.stroke();
      }
      var origin=[35,cv.h-35],names=["R","A","S"],cols=["#ffb4a2","#93dfbe","#91caff"];
      [[1,0,0],[0,1,0],[0,0,1]].forEach(function(axis,i){
        var px=origin[0]+24*dot(axis,cam.right),py=origin[1]-24*dot(axis,cam.up);
        ctx.strokeStyle=cols[i];ctx.fillStyle=cols[i];ctx.lineWidth=2;ctx.beginPath();ctx.moveTo(origin[0],origin[1]);ctx.lineTo(px,py);ctx.stroke();
        ctx.font="bold 11px system-ui";ctx.textAlign="center";ctx.fillText(names[i],px+5,py-4);
      });
      ctx.fillStyle="#bccada";ctx.font="11px system-ui";ctx.textAlign="right";ctx.fillText("Exact voxel faces · unsmoothed",cv.w-8,cv.h-8);
    }
    function drawAll() {
      if(!state)return;
      try {
        state.panels.forEach(drawPlane);drawMesh();
        var p=state.position,x=state.x,world=x.affine.slice(0,3).map(function(r){return r[3]+r[0]*p[0]+r[1]*p[1]+r[2]*p[2];});
        state.positionText.textContent="Crosshair RAS (mm): "+world.map(function(v){return v.toFixed(2);}).join(" · ")+" | voxel: "+p.map(function(v){return v+1;}).join(", ");
      } catch(err) {state.positionText.textContent=err.message;}
    }
    function render(x) {
      el.replaceChildren();el.classList.add("thx-viewer");
      el.setAttribute("aria-label","Linked chest CT slices and 3D surfaces");
      var s={x:x,intensity:decode(x.intensity),labels:decode(x.labels),position:x.initial.slice(),
             alpha:.5,width:x.window_width,level:x.window_level,azimuth:35,elevation:25,classes:{},panels:[],vertices:[],faces:[]};
      state=s;
      (x.classes || []).forEach(function(c){s.classes[c.label]={name:c.name,rgb:rgb(c.colour),visible:true,volume:c.volume_ml};});
      for(var vi=0;vi<x.mesh.vertices.length;vi+=3)s.vertices.push(x.mesh.vertices.slice(vi,vi+3));
      for(var ti=0;ti<x.mesh.triangles.length;ti+=3){
        var ids=x.mesh.triangles.slice(ti,ti+3),a=s.vertices[ids[0]],b=s.vertices[ids[1]],c=s.vertices[ids[2]],n=cross(sub(b,a),sub(c,a));
        s.faces.push({indices:ids,label:x.mesh.labels[ti/3],normal:mul(n,1/norm(n)),centre:a.map(function(v,i){return (v+b[i]+c[i])/3;})});
      }
      var toolbar=node("div",null,"thx-toolbar",el),reset=node("button","Reset view",null,toolbar);
      reset.type="button";
      var widthMax=Math.max(5000,2*(x.intensity_range[1]-x.intensity_range[0]));
      var ww=range(toolbar,"Window width",1,widthMax,1,s.width,function(v){s.width=v;drawAll();});
      var wl=range(toolbar,"Window level",Math.floor(Math.min(-1024,x.intensity_range[0])),Math.ceil(Math.max(3071,x.intensity_range[1])),1,s.level,function(v){s.level=v;drawAll();});
      var op=range(toolbar,"Mask opacity",0,1,.05,s.alpha,function(v){s.alpha=v;drawAll();});
      var field=node("fieldset",null,null,el);node("legend","Visible classes · source-mask volumes",null,field);
      var controls=node("div",null,"thx-controls",field),checks=[];
      Object.keys(s.classes).forEach(function(id){var cl=s.classes[id],label=node("label",null,null,controls),check=node("input",null,null,label);check.type="checkbox";check.checked=true;check.setAttribute("aria-label","Show "+cl.name);node("span",cl.name+" · "+cl.volume.toFixed(3)+" mL",null,label).style.color="rgb("+cl.rgb.join(",")+")";check.addEventListener("change",function(){cl.visible=check.checked;drawAll();});checks.push(check);});
      s.positionText=node("div",null,"thx-position",el);s.positionText.setAttribute("role","status");s.positionText.setAttribute("aria-live","polite");
      var grid=node("div",null,"thx-grid",el);
      [{axis:2,name:"Axial"},{axis:1,name:"Coronal"},{axis:0,name:"Sagittal"}].forEach(function(spec){
        var panel=node("section",null,"thx-panel",grid);node("h4",(x.oblique?"Native ":"")+spec.name,null,panel);
        var canvas=node("canvas",null,null,panel);canvas.setAttribute("role","img");canvas.setAttribute("aria-label",spec.name+" image with linked crosshair. Use the labelled slice sliders to navigate.");
        var item={axis:spec.axis,canvas:canvas};item.slider=range(panel,spec.name+" slice",1,x.dims[spec.axis],1,s.position[spec.axis]+1,function(v){s.position[spec.axis]=v-1;drawAll();});
        canvas.addEventListener("pointerdown",function(event){var m=item.mapping;if(!m)return;var rect=canvas.getBoundingClientRect(),py=event.clientY-rect.top,px=event.clientX-rect.left,v=(m.oy-py)/(m.scale*m.dv),u=((m.ox-px)/m.scale-v*m.skew)/m.du;s.position[m.u]=clamp(Math.floor(u),0,x.dims[m.u]-1);s.position[m.v]=clamp(Math.floor(v),0,x.dims[m.v]-1);s.panels.forEach(function(p){p.slider.set(s.position[p.axis]+1);});drawAll();});s.panels.push(item);
      });
      var meshPanel=node("section",null,"thx-panel",grid);node("h4","3D surfaces · world RAS",null,meshPanel);
      s.meshCanvas=node("canvas",null,null,meshPanel);s.meshCanvas.setAttribute("role","img");s.meshCanvas.setAttribute("aria-label","Shaded surfaces of the labelled classes. Use azimuth and elevation controls to rotate; the static preview and volume table are also available.");
      var az=range(meshPanel,"Azimuth",-180,180,1,s.azimuth,function(v){s.azimuth=v;drawMesh();});
      var elev=range(meshPanel,"Elevation",-89,89,1,s.elevation,function(v){s.elevation=v;drawMesh();});
      var save=node("button","Save 3D PNG",null,meshPanel);save.type="button";save.addEventListener("click",function(){var a=document.createElement("a");a.download="thorax-surfaces.png";a.href=s.meshCanvas.toDataURL("image/png");a.click();});
      var drag=null;s.meshCanvas.addEventListener("pointerdown",function(e){drag={x:e.clientX,y:e.clientY,a:s.azimuth,b:s.elevation};s.meshCanvas.setPointerCapture(e.pointerId);});
      s.meshCanvas.addEventListener("pointermove",function(e){if(!drag)return;s.azimuth=((drag.a+(e.clientX-drag.x)*.6+540)%360)-180;s.elevation=clamp(drag.b-(e.clientY-drag.y)*.6,-89,89);az.set(Math.round(s.azimuth));elev.set(Math.round(s.elevation));drawMesh();});
      s.meshCanvas.addEventListener("pointerup",function(){drag=null;});s.meshCanvas.addEventListener("pointercancel",function(){drag=null;});
      reset.addEventListener("click",function(){s.position=x.initial.slice();s.width=x.window_width;s.level=x.window_level;s.alpha=.5;s.azimuth=35;s.elevation=25;ww.set(s.width);wl.set(s.level);op.set(s.alpha);az.set(s.azimuth);elev.set(s.elevation);checks.forEach(function(c){c.checked=true;});Object.keys(s.classes).forEach(function(k){s.classes[k].visible=true;});s.panels.forEach(function(p){p.slider.set(s.position[p.axis]+1);});drawAll();});
      node("p",(x.oblique?"Oblique/sheared acquisition: these are native planes, not anatomical reslices. ":"")+"Click a slice to move the shared crosshair; sliders also work with the keyboard. Display intensity interval: "+x.intensity_step.toPrecision(3)+". Meshes and measurements retain the original mask. No image data are uploaded.","thx-note",el);
      drawAll();
    }
    return {renderValue:render,resize:function(){drawAll();}};
  }
});
