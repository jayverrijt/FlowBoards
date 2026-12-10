import 'dart:convert';

import 'package:flowboards/main.dart';
import 'package:flowboards/models/card_item.dart';
import 'package:flowboards/services/rest_board_repository.dart';
import 'package:flowboards/state/board_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('FlowBoards renders demo board, columns, and cards',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final controller = BoardController(
      startInDemoMode: true,
      startAuthenticated: true,
    );
    controller.setSection(SidebarSection.workItems);
    await controller.loadBoards();

    await tester.pumpWidget(FlowBoardsApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Workspace'), findsWidgets);
    expect(find.text('Backlog'), findsWidgets);
    expect(find.text('5 pts'), findsWidgets);
    expect(find.text('In Progress'), findsOneWidget);
    expect(find.text('Implement Axum GET /api/boards'), findsOneWidget);
  });

  test('RestBoardRepository sends GET, POST, PUT, DELETE requests correctly',
      () async {
    final calls = <String>[];

    final mockClient = MockClient((request) async {
      calls.add('${request.method} ${request.url.path}');
      if (request.method == 'GET' && request.url.path == '/api/boards') {
        return http.Response(
          jsonEncode([
            {
              'id': 'b1',
              'title': 'Rust Board',
              'description': '',
              'columns': [],
            }
          ]),
          200,
        );
      }
      if (request.method == 'POST' &&
          request.url.path == '/api/columns/c1/cards') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'id': 'card-99',
            'column_id': 'c1',
            'title': body['title'],
            'description': body['description'],
            'priority': body['priority'],
            'labels': body['labels'],
            'position': 0,
          }),
          201,
        );
      }
      if (request.method == 'PUT' && request.url.path == '/api/cards/card-99') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'id': 'card-99',
            'column_id': body['column_id'],
            'title': body['title'],
            'description': body['description'],
            'priority': body['priority'],
            'labels': body['labels'],
            'position': body['position'],
          }),
          200,
        );
      }
      if (request.method == 'DELETE' &&
          request.url.path == '/api/cards/card-99') {
        return http.Response('', 204);
      }
      return http.Response('Not found', 404);
    });

    final repo = RestBoardRepository(
      baseUrl: 'http://localhost:3000',
      client: mockClient,
    );

    final boards = await repo.getBoards();
    expect(boards.single.title, 'Rust Board');

    final created = await repo.createCard(
      columnId: 'c1',
      title: 'Test Card',
      priority: CardPriority.high,
      labels: ['rust'],
    );
    expect(created.id, 'card-99');

    final updated = await repo.updateCard(
      created.copyWith(columnId: 'c2', title: 'Moved Card'),
    );
    expect(updated.columnId, 'c2');
    expect(updated.title, 'Moved Card');

    await repo.deleteCard('card-99');

    expect(calls, [
      'GET /api/boards',
      'POST /api/columns/c1/cards',
      'PUT /api/cards/card-99',
      'DELETE /api/cards/card-99',
    ]);
  });
}
