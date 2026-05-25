import 'package:flutter/material.dart';
import 'package:spendly/features/auth/presentation/components/my_button.dart';
import 'package:spendly/features/home/presentation/components/create_page_sec.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CreateFamSec extends StatefulWidget {
  final ValueChanged<String> onFamilyCreated;

  const CreateFamSec({
    super.key,
    required this.onFamilyCreated,
  });

  @override
  State<CreateFamSec> createState() => _CreateFamSecState();
}

class _CreateFamSecState extends State<CreateFamSec>
    with SingleTickerProviderStateMixin {
  final TextEditingController familyController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;

  String? familyName;
  bool _isChecking = false;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _shakeAnimation = Tween<double>(begin: 0, end: 10).animate(
      CurvedAnimation(
        parent: _shakeController,
        curve: Curves.elasticIn,
      ),
    );

    _focusNode.addListener(() {
      setState(() {
        _isFocused = _focusNode.hasFocus;
      });
    });
  }

  @override
  void dispose() {
    _shakeController.dispose();
    _focusNode.dispose();
    familyController.dispose();
    super.dispose();
  }

  Future<bool> existingFamily() async {
    final response = await Supabase.instance.client
        .from('users1')
        .select()
        .eq('familyName', familyName!)
        .maybeSingle();

    return response != null;
  }

  void _navigateToCreatePage(BuildContext context, String familyName) {
    widget.onFamilyCreated(familyName);

    if (!mounted) return;

    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, animation, __) => CreatePageSec(
          familyName: familyName,
        ),
        transitionsBuilder: (_, animation, __, child) {
          const begin = Offset(1.0, 0.0);
          const end = Offset.zero;
          const curve = Curves.easeInOut;

          final tween =
              Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
          final offsetAnimation = animation.drive(tween);

          return SlideTransition(
            position: offsetAnimation,
            child: child,
          );
        },
      ),
    );
  }

  void _showSnackBar(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline_rounded, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void checkFamily() async {
    familyName = familyController.text.trim();

    if (familyName!.isEmpty) {
      _shakeController.forward().then((_) => _shakeController.reverse());
      _showSnackBar("Please insert a name for family.");
      return;
    }

    setState(() => _isChecking = true);

    final exists = await existingFamily();

    if (!mounted) return;

    setState(() => _isChecking = false);

    if (exists) {
      _shakeController.forward().then((_) => _shakeController.reverse());
      _showSnackBar("Family name already exists. Choose another");
    } else {
      _navigateToCreatePage(context, familyName!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _shakeAnimation,
      builder: (_, child) {
        return Transform.translate(
          offset: Offset(_shakeAnimation.value, 0),
          child: child,
        );
      },
      child: Column(
        key: const ValueKey("create"),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Info box
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context)
                  .colorScheme
                  .inversePrimary
                  .withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Theme.of(context)
                    .colorScheme
                    .inversePrimary
                    .withOpacity(0.2),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: Theme.of(context).colorScheme.inversePrimary,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    "Create a new family to share expenses with members",
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Label
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              "Family Name",
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),

          // TextField
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: _isFocused
                  ? [
                      BoxShadow(
                        color: Theme.of(context)
                            .colorScheme
                            .inversePrimary
                            .withOpacity(0.2),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : [],
            ),
            child: TextField(
              controller: familyController,
              focusNode: _focusNode,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                hintText: "e.g., The Smith Family",
                prefixIcon: const Icon(Icons.family_restroom_rounded),
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onSubmitted: (_) => checkFamily(),
            ),
          ),

          const SizedBox(height: 24),

          _isChecking
              ? const Center(child: CircularProgressIndicator())
              : MyButton(
                  onTap: checkFamily,
                  text: "Create Family",
                ),
        ],
      ),
    );
  }
}
