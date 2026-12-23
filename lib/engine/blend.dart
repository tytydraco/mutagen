/// How a filter's result combines with the picture under it.
///
/// The order is the number that shaders/compose.frag expects, so add new modes
/// at the end. [group] is how the picker sorts them.
enum BlendKind {
  normal('Normal', 'Basic'),
  dissolve('Dissolve', 'Basic'),
  multiply('Multiply', 'Darken'),
  screen('Screen', 'Lighten'),
  overlay('Overlay', 'Contrast'),
  softLight('Soft light', 'Contrast'),
  hardLight('Hard light', 'Contrast'),
  dodge('Dodge', 'Lighten'),
  burn('Burn', 'Darken'),
  linearBurn('Linear burn', 'Darken'),
  addition('Addition', 'Lighten'),
  subtract('Subtract', 'Darken'),
  difference('Difference', 'Invert'),
  exclusion('Exclusion', 'Invert'),
  divide('Divide', 'Lighten'),
  grainExtract('Grain extract', 'Contrast'),
  grainMerge('Grain merge', 'Contrast'),
  darken('Darken only', 'Darken'),
  lighten('Lighten only', 'Lighten'),
  vividLight('Vivid light', 'Contrast'),
  linearLight('Linear light', 'Contrast'),
  pinLight('Pin light', 'Contrast'),
  hardMix('Hard mix', 'Contrast'),
  negation('Negation', 'Invert'),
  reflect('Reflect', 'Lighten'),
  glow('Glow', 'Lighten'),
  phoenix('Phoenix', 'Invert'),
  reverseSubtract('Reverse subtract', 'Darken'),
  hue('Hue', 'Color'),
  saturation('Saturation', 'Color'),
  color('Color', 'Color'),
  luminosity('Luminosity', 'Color'),
  average('Average', 'Basic'),
  geometricMean('Geometric mean', 'Basic'),
  vectorSum('Vector sum', 'Lighten'),
  harmonic('Harmonic mean', 'Darken'),
  interpolate('Smooth mix', 'Contrast'),
  softDodge('Soft dodge', 'Lighten'),
  softBurn('Soft burn', 'Darken'),
  freeze('Freeze', 'Darken'),
  heat('Heat', 'Darken'),
  gammaDark('Gamma dark', 'Darken'),
  gammaLight('Gamma light', 'Lighten'),
  overflow('Overflow', 'Strange'),
  modulo('Modulo', 'Strange'),
  bitXor('Bit XOR', 'Strange'),
  bitAnd('Bit AND', 'Strange'),
  bitOr('Bit OR', 'Strange'),
  interference('Interference', 'Strange'),
  rings('Rings', 'Strange'),
  darkerColor('Darker color', 'Darken'),
  lighterColor('Lighter color', 'Lighten'),
  hueShift('Add hues', 'Color'),
  value('Value', 'Color'),
  addColor('Add color', 'Color'),
  lumaMultiply('Shade', 'Darken'),
  lumaScreen('Haze', 'Lighten'),
  equivalence('Equivalence', 'Invert'),
  compare('Compare', 'Strange'),
  weaveLines('Woven lines', 'Strange'),
  weaveChecks('Woven checks', 'Strange');

  const BlendKind(this.label, this.group);
  final String label, group;

  static const groups = ['Basic', 'Darken', 'Lighten', 'Contrast', 'Invert', 'Color', 'Strange'];
}

/// Every mode, in the order the picker shows them.
final blendsByGroup = [
  for (final g in BlendKind.groups) ...BlendKind.values.where((b) => b.group == g),
];

/// Where a filter shows. The order is the number that compose.frag expects.
enum MaskKind {
  none('Everywhere'),
  brightness('By brightness'),
  midtones('Midtones'),
  radial('Circle'),
  linear('Gradient'),
  noise('Patches', scaled: true, seeded: true),
  stripes('Stripes', scaled: true),
  saturation('By color strength'),
  hue('By hue'),
  edges('Edges of things'),
  rings('Rings', scaled: true),
  checks('Checks', scaled: true),
  dots('Dots', scaled: true),
  cells('Broken cells', scaled: true, seeded: true),
  rays('Rays', scaled: true),
  frame('Picture edges'),
  spiral('Spiral', scaled: true),
  marble('Marbling', scaled: true, seeded: true);

  const MaskKind(this.label, {this.scaled = false, this.seeded = false});
  final String label;
  final bool scaled, seeded;

  bool get hasAngle => const {linear, stripes, checks, dots, rays, spiral}.contains(this);
}

/// Which part of the picture a filter may change. Same ordering rule.
enum AffectKind {
  all('Everything'),
  red('Red only'),
  green('Green only'),
  blue('Blue only'),
  brightness('Brightness only'),
  color('Color only'),
  hue('Hue only'),
  saturation('Saturation only');

  const AffectKind(this.label);
  final String label;
}
