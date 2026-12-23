/// The order of both enums is the number that shaders/compose.frag expects.
enum BlendKind {
  normal('Normal'),
  dissolve('Dissolve'),
  multiply('Multiply'),
  screen('Screen'),
  overlay('Overlay'),
  softLight('Soft light'),
  hardLight('Hard light'),
  dodge('Dodge'),
  burn('Burn'),
  linearBurn('Linear burn'),
  addition('Addition'),
  subtract('Subtract'),
  difference('Difference'),
  exclusion('Exclusion'),
  divide('Divide'),
  grainExtract('Grain extract'),
  grainMerge('Grain merge'),
  darken('Darken only'),
  lighten('Lighten only'),
  vividLight('Vivid light'),
  linearLight('Linear light'),
  pinLight('Pin light'),
  hardMix('Hard mix'),
  negation('Negation'),
  reflect('Reflect'),
  glow('Glow'),
  phoenix('Phoenix'),
  reverseSubtract('Reverse subtract'),
  hue('Hue'),
  saturation('Saturation'),
  color('Color'),
  luminosity('Luminosity');

  const BlendKind(this.label);
  final String label;
}

enum MaskKind {
  none('Everywhere'),
  brightness('By brightness'),
  midtones('Midtones'),
  radial('Circle'),
  linear('Gradient'),
  noise('Patches'),
  stripes('Stripes'),
  saturation('By color strength'),
  hue('By hue');

  const MaskKind(this.label);
  final String label;

  bool get hasScale => this == noise || this == stripes;
  bool get hasAngle => this == linear || this == stripes;
}
