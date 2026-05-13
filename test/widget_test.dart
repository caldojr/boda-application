import 'package:boda/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('login screen renders with register link', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Email or Phone Number'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(find.text('register'), findsOneWidget);
  });

  testWidgets('register link opens registration form', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    await tester.tap(find.text('register'));
    await tester.pumpAndSettle();

    expect(find.text('Register'), findsOneWidget);
    expect(find.text('Email or Phone Number'), findsWidgets);
    expect(find.text('Password'), findsWidgets);
    expect(find.text('Select Role'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);
  });

  testWidgets('login opens home screen', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'name@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'secret1');
    await tester.tap(find.text('Login').last);
    await tester.pumpAndSettle();

    expect(find.text('Welcome, User'), findsOneWidget);
    expect(find.text('Create Business Account'), findsOneWidget);
  });

  testWidgets('home screen button opens create business account page', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'name@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'secret1');
    await tester.tap(find.text('Login').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create Business Account'));
    await tester.pumpAndSettle();

    expect(find.text('Create Business Account'), findsWidgets);
    expect(find.text('Business Registration'), findsOneWidget);
    expect(find.text('Business / Company Name'), findsOneWidget);
    expect(find.text('Business TIN'), findsOneWidget);
    expect(find.text('Rider Full Name'), findsNothing);
  });

  testWidgets('home screen does not show dashboard items', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'name@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'secret1');
    await tester.tap(find.text('Login').last);
    await tester.pumpAndSettle();

    expect(find.text('Dashboard'), findsNothing);
    expect(find.text('Users'), findsNothing);
    expect(find.text('Payments'), findsNothing);
    expect(find.text('Report'), findsNothing);
    expect(find.text('Log Out'), findsNothing);
  });

  testWidgets('save business account opens dashboard screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'name@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'secret1');
    await tester.tap(find.text('Login').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create Business Account'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Business / Company Name'),
      'NAAC Tech',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Business TIN'),
      '123456789',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Business Phone Number'),
      '+255712345678',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Physical Address / Location'),
      'Dar es Salaam, Kinondoni',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Business Description'),
      'NAAC Tech - Software & AI Automation Services',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Registration Date'),
      '2026-05-05',
    );

    await tester.tap(find.text('Save Business Account'));
    await tester.pumpAndSettle();

    expect(find.text('Business Dashboard'), findsOneWidget);
    expect(find.text('Dashboard'), findsWidgets);
    expect(find.text('Users'), findsOneWidget);
    expect(find.text('Payments'), findsOneWidget);
    expect(find.text('Report'), findsOneWidget);
    expect(find.text('Log Out'), findsOneWidget);
  });

  testWidgets('users page opens and allows owner to add multiple riders', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'name@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'secret1');
    await tester.tap(find.text('Login').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create Business Account'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Business / Company Name'),
      'NAAC Tech',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Business TIN'),
      '123456789',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Business Phone Number'),
      '+255712345678',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Physical Address / Location'),
      'Dar es Salaam, Kinondoni',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Business Description'),
      'NAAC Tech - Software & AI Automation Services',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Registration Date'),
      '2026-05-05',
    );

    await tester.tap(find.text('Save Business Account'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Users'));
    await tester.pumpAndSettle();

    expect(find.text('Manage Rider Accounts'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Rider Full Name'),
      'Asha Juma',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Rider Email'),
      'asha@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Rider Password'),
      'secret12',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Rider Phone Number'),
      '+255700000001',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Motorcycle Plate Number'),
      'MC 123 ABC',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Daily Repayment Target'),
      '10000 TZS',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Total Loan Amount'),
      '3500000 TZS',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Contract Duration'),
      '12 months',
    );

    await tester.tap(find.text('Add Rider Account'));
    await tester.pumpAndSettle();

    expect(find.text('Asha Juma'), findsOneWidget);
    expect(find.textContaining('Email: asha@example.com'), findsOneWidget);
    expect(find.textContaining('Phone: +255700000001'), findsOneWidget);

    await tester.tap(find.text('Open Rider Dashboard'));
    await tester.pumpAndSettle();

    expect(find.text('Rider Dashboard'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Payments'), findsOneWidget);
    expect(find.text('Payment History'), findsOneWidget);
    expect(find.text('Report'), findsOneWidget);
    expect(find.text('Loan'), findsOneWidget);
  });
}
