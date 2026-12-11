import { getGradientEndColor } from '../data/model/ShortcutModels';

@ComponentV2
export struct ShortcutIcon {
  @Param @Require iconValue: string;
  @Param @Require bgColor: string;
  @Param badgeSize: number = 42;
  @Param isLoading: boolean = false;

  private isLucide(): boolean {
    return this.iconValue.startsWith('lucide:');
  }

  private isCustom(): boolean {
    return this.iconValue.startsWith('custom:');
  }

  private getLucideRawPath(): string {
    const name = this.iconValue.substring('lucide:'.length);
    return `lucide/${name}.svg`;
  }

  private getCustomUri(): string {
    return this.iconValue.substring('custom:'.length);
  }

  private isCustomSvg(): boolean {
    return this.isCustom() && this.iconValue.toLowerCase().endsWith('.svg');
  }

  build() {
    Stack() {
      if (this.isLoading) {
        LoadingProgress()
          .width(this.badgeSize * 0.54)
          .height(this.badgeSize * 0.54)
          .color(Color.White)
      } else if (this.isCustomSvg()) {
        Image(this.getCustomUri())
          .width(this.badgeSize * 0.54)
          .height(this.badgeSize * 0.54)
          .objectFit(ImageFit.Contain)
      } else if (this.isCustom()) {
        Image(this.getCustomUri())
          .width(this.badgeSize)
          .height(this.badgeSize)
          .objectFit(ImageFit.Cover)
          .borderRadius(this.badgeSize * 0.28)
      } else if (this.isLucide()) {
        Image($rawfile(this.getLucideRawPath()))
          .width(this.badgeSize * 0.52)
          .height(this.badgeSize * 0.52)
          .objectFit(ImageFit.Contain)
      } else {
        SymbolGlyph($r(this.iconValue || 'sys.symbol.bolt_fill'))
          .fontSize(this.badgeSize * 0.5)
          .fontColor([Color.White])
      }
    }
    .width(this.badgeSize)
    .height(this.badgeSize)
    .borderRadius(this.badgeSize * 0.28)
    .linearGradient({
      angle: 135,
      colors: [[this.bgColor, 0.0], [getGradientEndColor(this.bgColor), 1.0]]
    })
    .alignContent(Alignment.Center)
  }
}
