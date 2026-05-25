/*
  CREATE FAMILY SECTION - UI MIGLIORATA

  Miglioramenti:
  - TextField personalizzato con stile moderno
  - Animazioni e feedback visivi
  - Validazione in tempo reale
  - Design coerente con il resto dell'app
  - Icone e spacing migliorati
*/

import 'package:flutter/material.dart';
import 'package:spendly/features/auth/presentation/components/create_page.dart';
import 'package:spendly/features/auth/presentation/components/my_button.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CreateFamilySection extends StatefulWidget {
  final ValueChanged<String> onFamilyCreated;
  final ValueChanged<int> getMember;
  final ValueChanged<List<String>> getMemberList;

  const CreateFamilySection({
    super.key,
    required this.onFamilyCreated,
    required this.getMember,
    required this.getMemberList,
  });

  @override
  State<CreateFamilySection> createState() => _CreateFamilySectionState();
}

class _CreateFamilySectionState extends State<CreateFamilySection> with SingleTickerProviderStateMixin {
  final TextEditingController familyController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  
  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;
  
  int _member = 0;
  String? familyName;
  List<String> _getMemberList = [];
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

  void _navigateToCreatePage(BuildContext context, String familyName) async {
    widget.onFamilyCreated(familyName);

    if (!mounted) return;

    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => CreatePage(
          familyName: familyName,
          getMember: (int value) {
            if (!mounted) return;
            setState(() {
              _member = value;
            });
            widget.getMember(value);
          },
          getMemberList: (List<String> value) {
            if (!mounted) return;
            setState(() {
              _getMemberList = value;
            });
            widget.getMemberList(_getMemberList);
          },
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(1.0, 0.0);
          const end = Offset.zero;
          const curve = Curves.easeInOut;

          var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
          var offsetAnimation = animation.drive(tween);

          return SlideTransition(position: offsetAnimation, child: child);
        },
      ),
    );
  }

  void _showSnackBar(String message, {bool isError = true}) {
    if (!mounted) return;
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ],
        ),
        backgroundColor: isError
            ? Theme.of(context).colorScheme.error
            : Theme.of(context).colorScheme.inversePrimary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void checkFamily() async {
    familyName = familyController.text.trim();

    if (familyName!.isEmpty) {
      _shakeController.forward().then((_) => _shakeController.reverse());
      _showSnackBar("Please enter a family name");
      return;
    }

    setState(() {
      _isChecking = true;
    });

    bool familyExists = await existingFamily();

    if (!mounted) return;

    setState(() {
      _isChecking = false;
    });

    if (familyExists) {
      _shakeController.forward().then((_) => _shakeController.reverse());
      _showSnackBar("This family name already exists. Please choose another");
    } else {
      _navigateToCreatePage(context, familyName!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _shakeAnimation,
      builder: (context, child) {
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
              color: Theme.of(context).colorScheme.inversePrimary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Theme.of(context).colorScheme.inversePrimary.withOpacity(0.2),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: Theme.of(context).colorScheme.inversePrimary,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "Create a new family to share expenses with members",
                    style: TextStyle(
                      fontSize: 13,
                      color: Theme.of(context).colorScheme.inversePrimary.withOpacity(0.8),
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 20),
          
          // Label
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              "Family Name",
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.inversePrimary,
              ),
            ),
          ),
          
          // TextField con design migliorato
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: _isFocused
                  ? [
                      BoxShadow(
                        color: Theme.of(context).colorScheme.inversePrimary.withOpacity(0.2),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : [],
            ),
            child: TextField(
              controller: familyController,
              focusNode: _focusNode,
              style: TextStyle(
                fontSize: 16,
                color: Theme.of(context).colorScheme.inversePrimary,
              ),
              decoration: InputDecoration(
                hintText: "e.g., The Smith Family",
                hintStyle: TextStyle(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.4),
                ),
                prefixIcon: Container(
                  margin: const EdgeInsets.all(12),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.inversePrimary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.family_restroom_rounded,
                    color: Theme.of(context).colorScheme.inversePrimary,
                    size: 20,
                  ),
                ),
                filled: true,
                fillColor: Theme.of(context).colorScheme.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                    width: 1.5,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                    width: 1.5,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                    color: Theme.of(context).colorScheme.inversePrimary,
                    width: 2,
                  ),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 18,
                ),
              ),
              textCapitalization: TextCapitalization.words,
              onSubmitted: (_) => checkFamily(),
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Bottone con loading indicator
          _isChecking
              ? Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.inversePrimary.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Theme.of(context).colorScheme.surface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        "Checking availability...",
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.surface,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                )
              : MyButton(
                  onTap: checkFamily,
                  text: "Create Family",
                ),
        ],
      ),
    );
  }
}