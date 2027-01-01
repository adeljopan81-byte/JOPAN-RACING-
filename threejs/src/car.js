import * as THREE from 'three';

// Smooth procedural GT prototype. A licensed, artist-made GLB is still the next step
// for production-grade panel gaps, glass and manufacturer-level proportions.
export function createDetailedHypercar({ paintColor = 0xb71924, numberText = '16' } = {}) {
  const car = new THREE.Group();
  car.name = 'JOPAN_GT_Prototype';
  const paint = new THREE.MeshPhysicalMaterial({ color: paintColor, metalness: 0.72, roughness: 0.19, clearcoat: 1, clearcoatRoughness: 0.055 });
  const carbon = new THREE.MeshStandardMaterial({ color: 0x090d12, metalness: 0.68, roughness: 0.28 });
  const glass = new THREE.MeshPhysicalMaterial({ color: 0x101c2b, metalness: 0.12, roughness: 0.075, transparent: true, opacity: 0.9, clearcoat: 1 });
  const rubber = new THREE.MeshStandardMaterial({ color: 0x090a0c, roughness: 0.94 });
  const alloy = new THREE.MeshStandardMaterial({ color: 0x9ba7b4, metalness: 0.96, roughness: 0.2 });
  const darkAlloy = new THREE.MeshStandardMaterial({ color: 0x252d37, metalness: 0.86, roughness: 0.25 });
  const red = new THREE.MeshStandardMaterial({ color: 0xd20d25, metalness: 0.45, roughness: 0.24 });
  const led = new THREE.MeshStandardMaterial({ color: 0xffffff, emissive: 0xb9eaff, emissiveIntensity: 2.4 });
  const tail = new THREE.MeshStandardMaterial({ color: 0xff1b32, emissive: 0xff001c, emissiveIntensity: 2.2 });
  const trim = new THREE.MeshStandardMaterial({ color: 0x59616b, metalness: 0.8, roughness: 0.32 });

  function add(geo, mat, pos, parent = car) {
    const m = new THREE.Mesh(geo, mat);
    m.position.set(...pos); m.castShadow = true; m.receiveShadow = true; parent.add(m);
    return m;
  }
  function tube(points, radius, mat, parent = car) {
    const curve = new THREE.CatmullRomCurve3(points.map(p => new THREE.Vector3(...p)));
    return add(new THREE.TubeGeometry(curve, 36, radius, 10, false), mat, [0,0,0], parent);
  }

  // Longitudinal cross-sections create a continuous, rounded body shell (nose points +Z).
  const sections = [
    [-2.55,0.10,0.36,0.48],[-2.25,0.62,0.50,0.60],[-1.65,0.91,0.59,0.67],
    [-0.95,1.02,0.63,0.74],[-0.25,0.98,0.65,0.76],[0.55,0.96,0.62,0.70],
    [1.25,0.88,0.56,0.61],[1.95,0.72,0.48,0.52],[2.42,0.28,0.38,0.43],[2.55,0.08,0.34,0.38]
  ];
  const curve = new THREE.CatmullRomCurve3(sections.map(s => new THREE.Vector3(s[0],s[1],s[2])));
  const ringCount = 100, around = 40, verts = [], indices = [];
  for (let i=0;i<=ringCount;i++) {
    const t=i/ringCount, p=curve.getPoint(t);
    const idx=Math.min(sections.length-2,Math.floor(t*(sections.length-1)));
    const local=t*(sections.length-1)-idx, width=THREE.MathUtils.lerp(sections[idx][3],sections[idx+1][3],local);
    for(let j=0;j<=around;j++){
      const a=j/around*Math.PI*2;
      const side=Math.sin(a), top=Math.cos(a);
      const y=0.28 + Math.max(0,top)*p.y*0.78 + Math.min(0,top)*0.13;
      const x=side*width*(0.78+0.22*Math.max(0,top));
      verts.push(x,y,p.x);
      if(i<ringCount&&j<around){const n=i*(around+1)+j;indices.push(n,n+around+1,n+1,n+1,n+around+1,n+around+2);}
    }
  }
  const bodyGeo=new THREE.BufferGeometry();
  bodyGeo.setAttribute('position',new THREE.Float32BufferAttribute(verts,3));bodyGeo.setIndex(indices);bodyGeo.computeVertexNormals();
  const shell=add(bodyGeo,paint,[0,0,0]); shell.material.side=THREE.DoubleSide;

  // Low cockpit canopy with dark glass and slim roof rails.
  const canopyGeo=new THREE.SphereGeometry(1,48,28);
  const canopy=add(canopyGeo,glass,[0,0.93,-0.28]);canopy.scale.set(0.59,0.43,1.03);
  for(const x of [-0.55,0.55]){
    tube([[x*0.72,0.94,0.55],[x,1.18,0.08],[x*0.82,1.12,-0.72],[x*0.48,0.88,-1.18]],0.025,paint);
  }
  // Front splitter, side skirts and rear diffuser.
  add(new THREE.BoxGeometry(2.28,0.065,0.62),carbon,[0,0.24,2.23]);
  add(new THREE.BoxGeometry(2.02,0.09,0.34),carbon,[0,0.22,-2.25]);
  for(const x of [-0.9,0.9]) add(new THREE.BoxGeometry(0.08,0.13,2.65),carbon,[x,0.29,0]);
  for(let i=-2;i<=2;i++) add(new THREE.BoxGeometry(0.055,0.18,0.48),carbon,[i*0.32,0.28,-2.25]);

  // Wheel assemblies: rubber sidewalls, metallic multi-spoke rims, discs and calipers.
  const wheels=[];
  const wheelPositions=[[-0.98,0.48,1.42],[0.98,0.48,1.42],[-0.98,0.48,-1.43],[0.98,0.48,-1.43]];
  for(let i=0;i<4;i++){
    const [x,y,z]=wheelPositions[i], wheel=new THREE.Group();
    wheel.position.set(x,y,z);wheel.userData.front=i<2;car.add(wheel);wheels.push(wheel);
    const tire=add(new THREE.TorusGeometry(0.405,0.125,18,56),rubber,[0,0,0],wheel);tire.rotation.y=Math.PI/2;
    const sidewall=add(new THREE.TorusGeometry(0.292,0.018,10,48),darkAlloy,[0.19,0,0],wheel);sidewall.rotation.y=Math.PI/2;
    const disc=add(new THREE.CylinderGeometry(0.275,0.275,0.12,48),alloy,[0,0,0],wheel);disc.rotation.z=Math.PI/2;
    const hub=add(new THREE.CylinderGeometry(0.085,0.085,0.16,24),darkAlloy,[0.02,0,0],wheel);hub.rotation.z=Math.PI/2;
    for(let s=0;s<10;s++){
      const a=s*Math.PI/5, spoke=add(new THREE.BoxGeometry(0.025,0.255,0.045),alloy,[0.105,Math.cos(a)*0.145,Math.sin(a)*0.145],wheel);
      spoke.rotation.x=-a;
    }
    add(new THREE.BoxGeometry(0.10,0.20,0.10),red,[x<0?0.12:-0.12,0.11,0.08],wheel);
    const arch=new THREE.TorusGeometry(0.51,0.075,12,48,Math.PI*1.08);
    const fender=add(arch,paint,[x*0.96,y+0.10,z]);fender.rotation.y=Math.PI/2;fender.rotation.z=-0.08;
  }

  // Aerodynamic rear wing with sculpted supports.
  for(const x of [-0.68,0.68]) add(new THREE.BoxGeometry(0.07,0.43,0.11),carbon,[x,1.0,-2.26]);
  const wing=add(new THREE.BoxGeometry(2.08,0.075,0.34),carbon,[0,1.22,-2.32]);wing.rotation.x=0.10;
  add(new THREE.BoxGeometry(1.96,0.045,0.14),carbon,[0,1.31,-2.38]);

  // Functional-looking intakes, mirrors, lights and exhaust outlets.
  for(const x of [-0.82,0.82]){
    add(new THREE.BoxGeometry(0.22,0.22,0.42),carbon,[x,0.58,-0.66]).rotation.x=-0.2;
    tube([[x*0.9,0.66,2.08],[x*0.72,0.73,2.24],[x*0.5,0.70,2.27]],0.035,led);
    tube([[x,0.61,-2.25],[x*0.55,0.64,-2.31]],0.035,tail);
    const mirror=add(new THREE.SphereGeometry(0.105,20,14),paint,[x*1.18,0.88,0.52]);mirror.scale.set(1.3,0.72,0.9);
    add(new THREE.BoxGeometry(0.045,0.05,0.25),carbon,[x*1.08,0.82,0.56]);
    const exhaust=add(new THREE.CylinderGeometry(0.075,0.075,0.16,20),alloy,[x*0.48,0.39,-2.35]);exhaust.rotation.x=Math.PI/2;
  }
  // Hood creases and side sculpting lines.
  for(const x of [-0.42,0.42]) tube([[x*0.65,0.69,2.12],[x,0.82,1.45],[x*1.08,0.85,0.68]],0.012,trim);
  for(const x of [-1,1]) tube([[x*0.92,0.48,1.15],[x*1.03,0.54,0.25],[x*0.92,0.49,-1.35]],0.018,carbon);

  // Racing number decals on both doors.
  const numberCanvas=document.createElement('canvas');numberCanvas.width=256;numberCanvas.height=128;
  const ctx=numberCanvas.getContext('2d');ctx.fillStyle='#f5f6f7';ctx.fillRect(0,0,256,128);
  ctx.fillStyle='#10151d';ctx.font='bold 86px Arial';ctx.textAlign='center';ctx.textBaseline='middle';ctx.fillText(numberText,128,67);
  const numberTex=new THREE.CanvasTexture(numberCanvas);
  for(const x of [-1,1]){
    const decal=add(new THREE.PlaneGeometry(0.48,0.24),new THREE.MeshBasicMaterial({map:numberTex,side:THREE.DoubleSide}),[x*0.99,0.69,-0.08]);
    decal.rotation.y=x<0?-Math.PI/2:Math.PI/2;
  }
  car.userData.wheels=wheels;
  car.userData.materials={paint,carbon,glass};
  car.scale.setScalar(0.9);
  return car;
}
