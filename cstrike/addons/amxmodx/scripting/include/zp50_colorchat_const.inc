#if defined _zp50_colorchat_const_included
  #endinput
#endif
#define _zp50_colorchat_const_included

// Overrides the ZP file of the same name: the trailer's green chat prefix instead of [ZP].
// A constant, because the compiler breaks on Chinese text in a #define.
stock const ZP_PREFIX[] = "^x04[遊戲提示] "
