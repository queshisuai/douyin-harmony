/**
 * HeartAnimation.ets
 * 
 * 双击爱心动画组件
 * 点击视频时显示爱心动画效果
 */

@Component
export struct HeartAnimation {
  @State scaleValue: number = 0;
  @State opacityValue: number = 1;

  aboutToAppear() {
    animateTo({ duration: 600, curve: Curve.EaseOut }, () => {
      this.scaleValue = 1.5;
      this.opacityValue = 0;
    });
  }

  build() {
    Image($r('app.media.icon_heart_red'))
      .width(120)
      .height(120)
      .objectFit(ImageFit.Contain)
      .fillColor('#FF5A5F')
      .scale({ x: this.scaleValue, y: this.scaleValue })
      .opacity(this.opacityValue)
      .align(Alignment.Center)
  }
}

