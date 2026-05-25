class ExpenseUser {
  final String? id;
  final String userId;
  final String userEmail;
  final String? familyName;
  final double amount;
  final String category;
  final String? description;
  final DateTime date;
  final bool isFamily;

  ExpenseUser({
    this.id,
    required this.userId,
    required this.userEmail,
    this.familyName,
    required this.amount,
    required this.category,
    this.description,
    required this.date,
    required this.isFamily,
  });

  /// 👉 per INSERT
  Map<String, dynamic> toInsertJson() {
    return {
      'user_id': userId,
      'user_email': userEmail,
      'family_name': isFamily ? familyName : null,
      'amount': amount,
      'category': category,
      'description': description,
      'expense_date': date.toIso8601String(),
      'is_family': isFamily,
    };
  }

  /// 👉 per UPDATE
  Map<String, dynamic> toUpdateJson() {
    return {
      'amount': amount,
      'category': category,
      'description': description,
      'expense_date': date.toIso8601String(),
      'is_family': isFamily,
      'family_name': isFamily ? familyName : null,
    };
  }

  factory ExpenseUser.fromJson(Map<String, dynamic> json) {
    return ExpenseUser(
      id: json['id'],
      userId: json['user_id'],
      userEmail: json['user_email'],
      familyName: json['family_name'],
      amount: (json['amount'] as num).toDouble(),
      category: json['category'],
      description: json['description'],
      date: DateTime.parse(json['expense_date']),
      isFamily: json['is_family'],
    );
  }
}