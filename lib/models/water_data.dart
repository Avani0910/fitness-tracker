class WaterData {
  final String date;
  final int amountMl;
  final int goalMl;

  const WaterData({
    required this.date,
    required this.amountMl,
    required this.goalMl,
  });

  Map<String, dynamic> toJson() {
    return {'date': date, 'amountMl': amountMl, 'goalMl': goalMl};
  }

  factory WaterData.fromJson(Map<String, dynamic> json) {
    return WaterData(
      date: json['date'],
      amountMl: json['amountMl'],
      goalMl: json['goalMl'],
    );
  }
}
