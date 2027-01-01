import * as THREE from 'three';

export class CarPhysics {
  constructor(car) {
    this.car = car;
    this.speed = 0;
    this.lateralSpeed = 0;
    this.steer = 0;
    this.yawVelocity = 0;
    this.drifting = false;
    this.maxSpeed = 88.9; // 320 km/h
    this.acceleration = 24;
    this.brakePower = 42;
    this.grip = 8.2;
    this.driftGrip = 2.2;
    this.wheelRadius = 0.445;
    this.forward = new THREE.Vector3();
    this.right = new THREE.Vector3();
  }

  update(dt, input) {
    const step = Math.min(dt, 0.035);
    const throttle = input.throttle ? 1 : 0;
    const brake = input.brake ? 1 : 0;
    this.drifting = Boolean(input.drift && this.speed > 7);
    const targetSteer = (input.right ? 1 : 0) - (input.left ? 1 : 0);
    this.steer = THREE.MathUtils.damp(this.steer, targetSteer, 7.5, step);

    if (throttle) this.speed = Math.min(this.maxSpeed, this.speed + this.acceleration * step);
    else this.speed = Math.max(0, this.speed - 2.1 * step);
    if (brake) this.speed = Math.max(0, this.speed - this.brakePower * step);

    const speedRatio = THREE.MathUtils.clamp(this.speed / this.maxSpeed, 0, 1.2);
    const downforce = 1 + 0.38 * speedRatio * speedRatio;
    const steeringAuthority = 0.22 + speedRatio * 0.72;
    const yawTarget = -this.steer * steeringAuthority * (this.drifting ? 1.32 : 0.82);
    this.yawVelocity = THREE.MathUtils.damp(this.yawVelocity, yawTarget, this.drifting ? 2.8 : 5.2, step);
    this.car.rotation.y += this.yawVelocity * step * (0.45 + speedRatio * 0.9);

    this.car.getWorldDirection(this.forward);
    this.right.set(this.forward.z, 0, -this.forward.x).normalize();
    const lateralTarget = this.steer * this.speed * (this.drifting ? 0.42 : 0.14);
    const grip = (this.drifting ? this.driftGrip : this.grip) * downforce;
    this.lateralSpeed = THREE.MathUtils.damp(this.lateralSpeed, lateralTarget, grip, step);
    const velocity = this.forward.clone().multiplyScalar(this.speed).addScaledVector(this.right, this.lateralSpeed);
    this.car.position.addScaledVector(velocity, step);

    // Procedural suspension response and wheel rotation.
    const rollTarget = -this.steer * (this.drifting ? 0.13 : 0.065) * Math.min(1, speedRatio + 0.2);
    this.car.rotation.z = THREE.MathUtils.damp(this.car.rotation.z, rollTarget, 5.5, step);
    this.car.position.y = 0.02 + Math.sin(performance.now() * 0.012) * 0.008 * speedRatio;
    for (const wheel of this.car.userData.wheels || []) {
      wheel.rotation.x += this.speed * step / this.wheelRadius;
      if (wheel.userData.front) wheel.rotation.y = THREE.MathUtils.damp(wheel.rotation.y, -this.steer * 0.32, 9, step);
    }
    return { speedKmh: Math.round(this.speed * 3.6), speedRatio, drifting: this.drifting };
  }
}
