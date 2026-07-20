import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/member.dart';

class MemberService {
  final FirebaseFirestore _firestore;

  MemberService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference get _membersRef => _firestore.collection('members');

  Stream<List<Member>> streamMembers() {
    return _membersRef.orderBy('createdAt', descending: true).snapshots().map(
          (snapshot) =>
              snapshot.docs.map((doc) => Member.fromFirestore(doc)).toList(),
        );
  }

  Future<bool> memberIdExists(String memberId) async {
    final doc = await _membersRef.doc(memberId).get();
    return doc.exists;
  }

  Future<void> addMember(Member member) async {
    await _membersRef.doc(member.memberId).set(member.toFirestore());
  }

  Future<void> updateMember(Member member) async {
    await _membersRef.doc(member.memberId).update(member.toFirestore());
  }

  Future<void> deleteMember(String memberId) async {
    await _membersRef.doc(memberId).delete();
  }

  /// Marks that a WhatsApp reminder was just sent to this member.
  Future<void> markReminderSent(String memberId) async {
    await _membersRef.doc(memberId).update({
      'lastReminderSentAt': Timestamp.fromDate(DateTime.now()),
    });
  }
}