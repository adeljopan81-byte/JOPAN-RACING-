import * as THREE from 'three';

// Procedural Le Mans hypercar reference model. Replace with a licensed GLB asset later.
export function createDetailedHypercar({ paintColor = 0xb91c22, rainIntensity = 0.35, numberText = '16' } = {}) {
  const car = new THREE.Group();
  car.name = 'JOPAN_Hypercar_LMP';
  const paint = new THREE.MeshPhysicalMaterial({ color: paintColor, metalness: 0.62, roughness: 0.2, clearcoat: 1, clearcoatRoughness: 0.075 });
  const carbon = new THREE.MeshStandardMaterial({ color: 0x11151b, metalness: 0.72, roughness: 0.31 });
  const glass = new THREE.MeshPhysicalMaterial({ color: 0x101c2a, metalness: 0.2, roughness: 0.075, transparent: true, opacity: 0.94, clearcoat: 1 });
  const tireMat = new THREE.MeshStandardMaterial({ color: 0x080a0d, roughness: 0.92 });
  const alloy = new THREE.MeshStandardMaterial({ color: 0x89939e, metalness: 0.92, roughness: 0.24 });
  const red = new THREE.MeshStandardMaterial({ color: 0xe3132d, metalness: 0.45, roughness: 0.27 });
  const led = new THREE.MeshStandardMaterial({ color: 0xffffff, emissive: 0xb8e8ff, emissiveIntensity: 2.8, metalness: 0.2, roughness: 0.2 });
  const tailLed = new THREE.MeshStandardMaterial({ color: 0xff182d, emissive: 0xff001c, emissiveIntensity: 2.2 });
  const shadowMeshes = [];

  // Deterministic subtle rain micro-normal; no per-frame canvas work.
  if (rainIntensity > 0) {
    const canvas = document.createElement('canvas'); canvas.width = canvas.height = 128;
    const ctx = canvas.getContext('2d'); ctx.fillStyle = '#8080ff'; ctx.fillRect(0, 0, 128, 128);
    for (let i = 0; i < 180; i++) {
      const x = (i * 47) % 128, y = (i * 83) % 128, r = 0.6 + (i % 4) * 0.45;
      ctx.fillStyle = 'rgba(220,230,255,0.22)'; ctx.beginPath(); ctx.arc(x, y, r, 0, Math.PI * 2); ctx.fill();
    }
    const drops = new THREE.CanvasTexture(canvas); drops.wrapS = drops.wrapT = THREE.RepeatWrapping; drops.repeat.set(3, 3);
    paint.bumpMap = drops; paint.bumpScale = 0.012 * rainIntensity;
  }

  function mesh(geometry, material, position, parent = car) {
    const m = new THREE.Mesh(geometry, material); m.position.set(...position); m.castShadow = true; m.receiveShadow = true; parent.add(m); shadowMeshes.push(m); return m;
  }
  function beam(points, radius, material, parent = car) {
    const curve = new THREE.CatmullRomCurve3(points.map(p => new THREE.Vector3(...p)));
    return mesh(new THREE.TubeGeometry(curve, 24, radius, 8, false), material, [0,0,0], parent);
  }

  // Low-slung sculpted central chassis with a tapered nose and rear haunch.
  const profile = new THREE.Shape();
  profile.moveTo(-2.55, 0.2); profile.lineTo(-2.38, 0.78); profile.lineTo(-1.35, 0.9);
  profile.lineTo(-0.48, 1.17); profile.lineTo(0.5, 1.05); profile.lineTo(1.55, 0.58);
  profile.lineTo(2.55, 0.28); profile.lineTo(2.5, 0.13); profile.lineTo(-2.5, 0.13); profile.closePath();
  const bodyGeo = new THREE.ExtrudeGeometry(profile, { depth: 1.72, bevelEnabled: true, bevelThickness: 0.13, bevelSize: 0.11, bevelSegments: 5, curveSegments: 12 });
  bodyGeo.center();
  const body = mesh(bodyGeo, paint, [0, 0.61, 0]); body.rotation.y = Math.PI / 2;

  // Front splitter, rear diffuser and twin-plane racing wing.
  mesh(new THREE.BoxGeometry(2.5, 0.075, 0.72), carbon, [0, 0.18, 2.32]);
  mesh(new THREE.BoxGeometry(2.22, 0.12, 0.62), carbon, [0, 0.2, -2.18]);
  for (const x of [-0.78, -0.26, 0.26, 0.78]) mesh(new THREE.BoxGeometry(0.055, 0.2, 0.58), carbon, [x, 0.28, -2.2]);
  mesh(new THREE.BoxGeometry(2.3, 0.085, 0.34), carbon, [0, 1.27, -2.42]).rotation.x = 0.13;
  mesh(new THREE.BoxGeometry(2.22, 0.055, 0.17), carbon, [0, 1.42, -2.52]).rotation.x = 0.27;
  for (const x of [-0.76, 0.76]) mesh(new THREE.BoxGeometry(0.075, 0.42, 0.13), carbon, [x, 1.12, -2.39]);

  // Cockpit canopy, dorsal fin and side air intakes.
  const canopy = mesh(new THREE.SphereGeometry(0.72, 32, 20, 0, Math.PI * 2, 0, Math.PI * 0.53), glass, [0, 1.0, -0.08]);
  canopy.scale.set(1.0, 0.72, 1.82);
  const finShape = new THREE.Shape(); finShape.moveTo(-1.8,0.82); finShape.lineTo(-0.48,1.24); finShape.lineTo(-0.24,0.84); finShape.closePath();
  const finGeo = new THREE.ExtrudeGeometry(finShape, { depth: 0.065, bevelEnabled: true, bevelThickness: 0.018, bevelSize: 0.02, bevelSegments: 2 }); finGeo.center();
  const fin = mesh(finGeo, paint, [0, 1.06, -1.28]); fin.rotation.y = Math.PI / 2;
  for (const x of [-0.83, 0.83]) {
    const intake = mesh(new THREE.BoxGeometry(0.22, 0.26, 0.72), carbon, [x, 0.58, -0.68]); intake.rotation.x = -0.15;
    mesh(new THREE.BoxGeometry(0.26, 0.12, 0.24), carbon, [x * 1.16, 0.92, 0.52]);
  }

  // Four detailed wheel assemblies, brake discs and red calipers.
  const wheels = [];
  const wheelPositions = [[-1.03,0.46,1.48], [1.03,0.46,1.48], [-1.03,0.46,-1.48], [1.03,0.46,-1.48]];
  for (let i = 0; i < wheelPositions.length; i++) {
    const [x,y,z] = wheelPositions[i];
    const wheel = new THREE.Group(); wheel.position.set(x,y,z); wheel.userData.front = i < 2; car.add(wheel); wheels.push(wheel);
    const tireGeo = new THREE.CylinderGeometry(0.445,0.445,0.36,40,1); tireGeo.rotateZ(Math.PI/2);
    mesh(tireGeo, tireMat, [0,0,0], wheel);
    const discGeo = new THREE.CylinderGeometry(0.285,0.285,0.375,32); discGeo.rotateZ(Math.PI/2);
    mesh(discGeo, alloy, [0,0,0], wheel);
    const hubGeo = new THREE.CylinderGeometry(0.105,0.105,0.39,24); hubGeo.rotateZ(Math.PI/2);
    mesh(hubGeo, carbon, [0,0,0], wheel);
    for (let spoke = 0; spoke < 10; spoke++) {
      const a = spoke * Math.PI / 5;
      const s = mesh(new THREE.BoxGeometry(0.026,0.24,0.035), alloy, [0, Math.cos(a)*0.17, Math.sin(a)*0.17], wheel);
      s.rotation.x = -a;
    }
    mesh(new THREE.BoxGeometry(0.12,0.2,0.12), red, [x < 0 ? 0.15 : -0.15,0.12,0.08], wheel);
    // Sculpted partial arch above each tyre.
    const arch = new THREE.TorusGeometry(0.53,0.105,12,36,Math.PI*1.05);
    const fender = mesh(arch, paint, [x*0.96,y+0.12,z]); fender.rotation.y = Math.PI/2; fender.rotation.z = -0.18;
  }

  // LED headlight signatures and rear light bars.
  for (const x of [-0.88,0.88]) {
    beam([[x,0.58,2.17],[x*0.92,0.72,2.28],[x*0.76,0.79,2.24]],0.035,led);
    beam([[x,0.54,-2.32],[x*0.78,0.59,-2.38]],0.032,tailLed);
  }
  // Mirrors, windshield wiper and small tow hooks.
  const wiper = mesh(new THREE.BoxGeometry(0.035,0.48,0.025), carbon, [0,1.12,0.72]); wiper.rotation.x = -0.7;
  for (const x of [-1,1]) {
    const mirror = mesh(new THREE.SphereGeometry(0.12,16,10), paint, [x*1.22,0.9,0.54]); mirror.scale.set(1.35,0.72,0.9);
    mesh(new THREE.BoxGeometry(0.04,0.05,0.28), carbon, [x*1.12,0.84,0.58]);
    const badge = mesh(new THREE.PlaneGeometry(0.38,0.34), new THREE.MeshBasicMaterial({color:0xffffff}), [x*1.02,0.72,0.1]); badge.rotation.y = x < 0 ? -Math.PI/2 : Math.PI/2;
  }
  // Side number graphic.
  const numberCanvas = document.createElement('canvas'); numberCanvas.width = 128; numberCanvas.height = 128;
  const nctx = numberCanvas.getContext('2d'); nctx.fillStyle = '#f4f5f7'; nctx.fillRect(0,0,128,128);
  nctx.fillStyle = '#111827'; nctx.font = 'bold 78px Arial'; nctx.textAlign = 'center'; nctx.textBaseline = 'middle'; nctx.fillText(numberText,64,66);
  const numberTexture = new THREE.CanvasTexture(numberCanvas);
  for (const x of [-1.045,1.045]) {
    const plate = mesh(new THREE.PlaneGeometry(0.42,0.38), new THREE.MeshBasicMaterial({map:numberTexture, side:THREE.DoubleSide}), [x,0.72,0.1]);
    plate.rotation.y = x < 0 ? -Math.PI/2 : Math.PI/2;
  }

  car.userData.wheels = wheels;
  car.userData.shadowMeshes = shadowMeshes;
  car.userData.materials = { paint, carbon, glass };
  car.scale.setScalar(0.9);
  return car;
}
