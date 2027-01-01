import * as THREE from 'three';
import { RoomEnvironment } from 'three/addons/environments/RoomEnvironment.js';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { createDetailedHypercar } from './car.js';
import { CarPhysics } from './physics.js';

const canvas=document.querySelector('#scene');
const renderer=new THREE.WebGLRenderer({canvas,antialias:true,powerPreference:'high-performance'});
renderer.setPixelRatio(Math.min(window.devicePixelRatio||1,1.6));
renderer.setSize(window.innerWidth,window.innerHeight);
renderer.shadowMap.enabled=true;renderer.shadowMap.type=THREE.PCFSoftShadowMap;
renderer.outputColorSpace=THREE.SRGBColorSpace;
renderer.toneMapping=THREE.ACESFilmicToneMapping;renderer.toneMappingExposure=1.05;

// A studio environment gives the metallic paint and glass real reflected light.
const pmrem=new THREE.PMREMGenerator(renderer);
const environment=pmrem.fromScene(new RoomEnvironment(),0.04);
const scene=new THREE.Scene();
scene.environment=environment.texture;
scene.background=new THREE.Color(0x8799aa);
scene.fog=new THREE.Fog(0x8799aa,55,230);
const camera=new THREE.PerspectiveCamera(60,innerWidth/innerHeight,0.1,420);
camera.position.set(0,4.1,9.4);
scene.add(new THREE.HemisphereLight(0xdcecff,0x30343b,1.55));
const sun=new THREE.DirectionalLight(0xffe4c8,3.4);sun.position.set(-9,17,10);sun.castShadow=true;
sun.shadow.mapSize.set(1536,1536);sun.shadow.camera.left=-17;sun.shadow.camera.right=17;sun.shadow.camera.top=18;sun.shadow.camera.bottom=-18;sun.shadow.bias=-0.00012;scene.add(sun);
const rim=new THREE.DirectionalLight(0x8fcaff,1.65);rim.position.set(8,6,-12);scene.add(rim);
const fill=new THREE.DirectionalLight(0xffffff,0.55);fill.position.set(0,5,12);scene.add(fill);

// Procedural fine asphalt grain; generated once and reused as a texture.
const asphalt=document.createElement('canvas');asphalt.width=asphalt.height=512;
const ac=asphalt.getContext('2d');ac.fillStyle='#353a40';ac.fillRect(0,0,512,512);
let seed=781;const rand=()=>{seed=(seed*1664525+1013904223)>>>0;return seed/4294967296;};
for(let i=0;i<18000;i++){const v=rand();ac.fillStyle=v>0.5?'rgba(210,216,222,0.10)':'rgba(0,0,0,0.13)';const s=0.4+rand()*1.5;ac.fillRect(rand()*512,rand()*512,s,s);}
const asphaltTex=new THREE.CanvasTexture(asphalt);asphaltTex.wrapS=asphaltTex.wrapT=THREE.RepeatWrapping;asphaltTex.repeat.set(22,34);asphaltTex.colorSpace=THREE.SRGBColorSpace;asphaltTex.anisotropy=8;
const ground=new THREE.Mesh(new THREE.PlaneGeometry(260,420),new THREE.MeshStandardMaterial({map:asphaltTex,color:0xffffff,roughness:0.94,metalness:0.02}));
ground.rotation.x=-Math.PI/2;ground.position.y=-0.08;ground.receiveShadow=true;scene.add(ground);
const lineMat=new THREE.MeshStandardMaterial({color:0xe9edf1,roughness:0.75});
function stripe(x,z,w,d,mat=lineMat,y=0.005){const m=new THREE.Mesh(new THREE.BoxGeometry(w,0.012,d),mat);m.position.set(x,y,z);scene.add(m);}
for(const x of [-5.5,5.5])stripe(x,0,0.12,340);
for(let z=-150;z<180;z+=18)stripe(0,z,0.12,5);
const curbRed=new THREE.MeshStandardMaterial({color:0xd52d35,roughness:0.8}),curbWhite=new THREE.MeshStandardMaterial({color:0xf1f0e9,roughness:0.8});
for(let i=0;i<34;i++){const z=-150+i*9;stripe(-6.25,z,1,4,i%2?curbWhite:curbRed,0.02);stripe(6.25,z,1,4,i%2?curbRed:curbWhite,0.02);}
for(let i=0;i<16;i++){const z=-130+i*17;const cone=new THREE.Mesh(new THREE.ConeGeometry(0.32,0.82,16),new THREE.MeshStandardMaterial({color:0xff762b,roughness:0.65}));cone.position.set(i%2?4.4:-4.4,0.41,z);cone.castShadow=true;scene.add(cone);}

const carRoot=new THREE.Group();scene.add(carRoot);
let car=createDetailedHypercar({paintColor:0xb71924,numberText:'16'});carRoot.add(car);
const physics=new CarPhysics(carRoot);
const loader=new GLTFLoader();
loader.load('/assets/hypercar.glb',gltf=>{
  const imported=gltf.scene;imported.scale.setScalar(1);
  imported.traverse(n=>{if(n.isMesh){n.castShadow=true;n.receiveShadow=true;}});
  carRoot.remove(car);car=imported;carRoot.add(car);physics.car=car;
},undefined,()=>{});

const input={left:false,right:false,throttle:false,brake:false,drift:false};
function bindHold(id,key){const el=document.getElementById(id);const on=e=>{e.preventDefault();input[key]=true;el.classList.add('active');};const off=e=>{e.preventDefault();input[key]=false;el.classList.remove('active');};el.addEventListener('pointerdown',on);for(const ev of ['pointerup','pointercancel','pointerleave'])el.addEventListener(ev,off);}
bindHold('left','left');bindHold('right','right');bindHold('gas','throttle');bindHold('brake','brake');bindHold('drift','drift');
const keyMap={ArrowLeft:'left',a:'left',ArrowRight:'right',d:'right',ArrowUp:'throttle',w:'throttle',ArrowDown:'brake',s:'brake',' ':'drift'};
addEventListener('keydown',e=>{const k=keyMap[e.key];if(k){e.preventDefault();input[k]=true;}});
addEventListener('keyup',e=>{const k=keyMap[e.key];if(k){e.preventDefault();input[k]=false;}});
addEventListener('blur',()=>Object.keys(input).forEach(k=>input[k]=false));
const speedEl=document.querySelector('#speed'),gearEl=document.querySelector('#gear'),modeEl=document.querySelector('#driveMode'),loading=document.querySelector('#loading');
let last=performance.now(),cameraLook=new THREE.Vector3();
function animate(now){
 requestAnimationFrame(animate);const dt=Math.min((now-last)/1000,0.04);last=now;
 const state=physics.update(dt,input);
 speedEl.textContent=String(state.speedKmh).padStart(3,'0');
 gearEl.textContent=String(Math.max(1,Math.min(8,Math.floor(state.speedKmh/42)+1)));
 modeEl.textContent=state.drifting?'DRIFT':'SPORT';
 const desired=new THREE.Vector3(carRoot.position.x*0.42,4+state.speedRatio*0.65,carRoot.position.z+8.7+state.speedRatio*1.2);
 camera.position.lerp(desired,1-Math.exp(-3.2*dt));
 cameraLook.set(carRoot.position.x*0.16,0.72,carRoot.position.z-2.8);camera.lookAt(cameraLook);
 camera.fov=THREE.MathUtils.damp(camera.fov,60+state.speedRatio*5.5,3,dt);camera.updateProjectionMatrix();
 renderer.render(scene,camera);
}
requestAnimationFrame(animate);setTimeout(()=>loading.classList.add('hidden'),850);
function resize(){camera.aspect=innerWidth/innerHeight;camera.updateProjectionMatrix();renderer.setSize(innerWidth,innerHeight);renderer.setPixelRatio(Math.min(devicePixelRatio||1,1.6));}
addEventListener('resize',resize);
document.addEventListener('visibilitychange',()=>{if(document.hidden)Object.keys(input).forEach(k=>input[k]=false);});
