import 'package:material_ui/material_ui.dart';

class PinLockScreen extends StatefulWidget {
  const PinLockScreen({
    super.key,
    required this.expectedPin,
    required this.onUnlocked,
  });

  final String expectedPin;
  final VoidCallback onUnlocked;

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> {
  String _entered = '';
  String? _error;

  void _pressDigit(String digit) {
    if (_entered.length >= 4) {
      return;
    }
    setState(() {
      _entered += digit;
      _error = null;
    });
    if (_entered.length == 4) {
      if (_entered == widget.expectedPin) {
        widget.onUnlocked();
      } else {
        setState(() {
          _entered = '';
          _error = 'Incorrect PIN. Try again.';
        });
      }
    }
  }

  void _backspace() {
    if (_entered.isEmpty) {
      return;
    }
    setState(() {
      _entered = _entered.substring(0, _entered.length - 1);
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(Icons.lock_outline, size: 48, color: scheme.primary),
                  const SizedBox(height: 12),
                  Text(
                    'Enter PIN to Unlock',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List<Widget>.generate(4, (index) {
                      final filled = index < _entered.length;
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 10),
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: filled ? scheme.primary : Colors.transparent,
                          border: Border.all(
                            color: filled ? scheme.primary : scheme.outline,
                            width: 2,
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 20,
                    child: _error != null
                        ? Text(
                            _error!,
                            style: TextStyle(color: scheme.error),
                          )
                        : null,
                  ),
                  const SizedBox(height: 16),
                  GridView.count(
                    shrinkWrap: true,
                    crossAxisCount: 3,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.3,
                    children: <Widget>[
                      for (final d in <String>[
                        '1',
                        '2',
                        '3',
                        '4',
                        '5',
                        '6',
                        '7',
                        '8',
                        '9',
                      ])
                        OutlinedButton(
                          onPressed: () => _pressDigit(d),
                          child: Text(
                            d,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                      const SizedBox.shrink(),
                      OutlinedButton(
                        onPressed: () => _pressDigit('0'),
                        child: Text(
                          '0',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      IconButton.outlined(
                        tooltip: 'Backspace',
                        onPressed: _backspace,
                        icon: const Icon(Icons.backspace_outlined),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
