// Software GL (including Apple's iOS Simulator) can take longer to rasterize
// a multisampled, full-density surface than the time between display ticks.
export function isSoftwareRenderer(renderer: string) {
  return /software renderer|swiftshader|llvmpipe|softpipe/i.test(renderer);
}

export function surfaceScale(software: boolean, density: number) {
  return software ? Math.max(1, density / 1.5) : 1;
}
