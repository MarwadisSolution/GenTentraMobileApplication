/// Shared portrait and grid heights for the Country and Party pages.
class LeadershipCardSizes {
  const LeadershipCardSizes(this.screenWidth);

  final double screenWidth;

  double get featuredImageHeight => screenWidth * (339 / 375);
  double get memberImageHeight => screenWidth * 0.50;
  double get memberCardHeight => screenWidth * 0.65;
}
