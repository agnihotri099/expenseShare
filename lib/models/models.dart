class Person {
  final String id;
  final String name;
  final String email;
  final double balance; // + they owe you, - you owe them
  const Person(this.id, this.name, this.email, this.balance);
}

class Group {
  final String id;
  final String name;
  final String type;
  final List<Person> members;
  final double balance;
  /// Group currency code; null = legacy group, shown in the user's primary currency.
  final String? currency;
  const Group(this.id, this.name, this.type, this.members, this.balance, {this.currency});
}

class Expense {
  final String id;
  final String title;
  final String category;
  final double amount;
  final String payer;
  final String date;
  final String group;
  final double yourShare;
  /// How much the signed-in user paid towards this expense (0 if not a payer).
  final double yourPaid;
  /// Currency of the group this expense belongs to (null = primary currency).
  final String? currency;
  const Expense(this.id, this.title, this.category, this.amount, this.payer, this.date, this.group, this.yourShare,
      {this.yourPaid = 0, this.currency});

  /// Net effect on the signed-in user: positive = owed money, negative = owes.
  double get yourNet => yourPaid - yourShare;
}

class AppNotification {
  /// Firestore document ID — used to mark the notification as read.
  final String id;
  final String title;
  final String body;
  final String time;
  /// expense | settle | friend | group | reminder | friend_request
  final String type;
  final bool unread;
  // friend_request extras
  final String? requestId;
  final String? actorUid;
  final String? actorName;
  final String? actorEmail;
  const AppNotification(
    this.id,
    this.title,
    this.body,
    this.time,
    this.type,
    this.unread, {
    this.requestId,
    this.actorUid,
    this.actorName,
    this.actorEmail,
  });
}
