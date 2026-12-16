import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:red_ant_merchant/core/services/document_export_service.dart';
import 'package:red_ant_merchant/features/profile/terms_screen.dart';

void main() {
  test('every agreement builds a real PDF', () async {
    final specs = [merchantTermsPdf, for (final d in [PolicyDoc.privacy, PolicyDoc.fees, PolicyDoc.foodSafety, PolicyDoc.community]) d.pdf];
    for (final spec in specs) {
      final bytes = await DocumentExportService.policyPdf(spec);
      expect(latin1.decode(bytes.sublist(0, 5)), '%PDF-', reason: spec.fileName);
      expect(latin1.decode(bytes.sublist(bytes.length - 8)).contains('%%EOF'), isTrue, reason: spec.fileName);
      expect(spec.storeName, 'Hera Co. Bakery');
      expect(spec.acceptedBy, 'Hera Chan (Owner)');
    }
    expect(PolicyDoc.privacy.pdf.fileName, 'Red_Ant_Merchant_Privacy_Policy_v2.4.pdf');
    expect(PolicyDoc.privacy.pdf.footerNote, 'Accepted on 1 Sep 2026 by Hera Chan (Owner)');
  });

  test('store data ZIP has the three CSVs and a README', () {
    expect(DocumentExportService.storeDataFileName, 'Hera_Co_Bakery_Store_Data.zip');
    final zip = ZipDecoder().decodeBytes(DocumentExportService.storeDataZip());
    final names = zip.files.map((f) => f.name).toSet();
    expect(names, {'orders.csv', 'menu_products.csv', 'payouts_reports.csv', 'README.txt'});
    final orders = utf8.decode(zip.files.firstWhere((f) => f.name == 'orders.csv').content as List<int>);
    expect(orders.contains('order_id,placed_at'), isTrue);
    final payouts = utf8.decode(zip.files.firstWhere((f) => f.name == 'payouts_reports.csv').content as List<int>);
    expect(payouts.contains('2105.10'), isTrue);
  });
}
