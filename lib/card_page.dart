import 'package:flutter/material.dart';
import 'package:securepay/add_card_page.dart';
import 'package:securepay/widgets/app_navigation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// A simple data model for a saved card
class SavedCard {
  final String cardBrand;
  final String maskedNumber;
  final String expiryDate;
  bool isDefault;

  SavedCard({
    required this.cardBrand,
    required this.maskedNumber,
    required this.expiryDate,
    this.isDefault = false,
  });
}

class CardPageWidget extends StatefulWidget {
  const CardPageWidget({super.key});

  static String routeName = 'CardPage';
  static String routePath = '/cardPage';

  @override
  State<CardPageWidget> createState() => _CardPageWidgetState();
}

class _CardPageWidgetState extends State<CardPageWidget> {
  final scaffoldKey = GlobalKey<ScaffoldState>();
  int selectedTabIndex = 2;

  final List<SavedCard> _savedCards = [];
  bool _isLoading = true;

  /// ✅ Fetch saved cards from Supabase
  Future<void> _fetchSavedCards() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;

      if (user == null) {
        setState(() {
          _savedCards.clear();
          _isLoading = false;
        });
        return;
      }

      final response = await Supabase.instance.client
          .from('cards')
          .select()
          .eq('user_id', user.id);

      setState(() {
        _savedCards.clear();
        for (var card in response) {
          _savedCards.add(
            SavedCard(
              cardBrand: card['brand'] ?? 'Card',
              maskedNumber: card['last4'] ?? '****',
              expiryDate: '${card['expiry_month']}/${card['expiry_year']}',
              isDefault: card['is_default'] ?? false,
            ),
          );
        }
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error fetching cards: $e')),
      );
    }
  }

  /// ✅ Remove a saved card
  void _removeCard(SavedCard card) async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      // Delete card from Supabase
      await Supabase.instance.client
          .from('cards')
          .delete()
          .eq('user_id', user.id)
          .eq('last4', card.maskedNumber);

      setState(() {
        _savedCards.remove(card);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Card removed successfully.')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to remove card: $e')),
      );
    }
  }

  /// ✅ Set default card
  void _setDefaultCard(SavedCard card) async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      // First, set all cards to not default
      await Supabase.instance.client
          .from('cards')
          .update({'is_default': false})
          .eq('user_id', user.id);

      // Set this card as default
      await Supabase.instance.client
          .from('cards')
          .update({'is_default': true})
          .eq('user_id', user.id)
          .eq('last4', card.maskedNumber);

      // Update locally
      setState(() {
        for (var savedCard in _savedCards) {
          savedCard.isDefault = false;
        }
        card.isDefault = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '${card.cardBrand} ending in ${card.maskedNumber} is now your default.'),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to set default card: $e')),
      );
    }
  }

  Widget _buildSavedCardItem(SavedCard card) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      child: ListTile(
        leading: Icon(_getCardIcon(card.cardBrand), size: 40),
        title: Text(
          '${card.cardBrand} ending in ${card.maskedNumber}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text('Expires: ${card.expiryDate}'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (card.isDefault)
              const Padding(
                padding: EdgeInsets.only(right: 8.0),
                child: Icon(Icons.check_circle, color: Colors.green),
              ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'default') {
                  _setDefaultCard(card);
                } else if (value == 'remove') {
                  _removeCard(card);
                }
              },
              itemBuilder: (BuildContext context) {
                return <PopupMenuEntry<String>>[
                  if (!card.isDefault)
                    const PopupMenuItem<String>(
                      value: 'default',
                      child: Text('Set as Default'),
                    ),
                  const PopupMenuItem<String>(
                    value: 'remove',
                    child: Text('Remove Card'),
                  ),
                ];
              },
            ),
          ],
        ),
      ),
    );
  }

  IconData _getCardIcon(String brand) {
    switch (brand.toLowerCase()) {
      case 'visa':
        return Icons.credit_card;
      case 'mastercard':
        return Icons.credit_card;
      default:
        return Icons.credit_card;
    }
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          if (_savedCards.isEmpty) ...[
            const Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.credit_card_rounded,
                      size: 80,
                      color: Color(0xFF110580),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'My Cards',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2C3E50),
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'You have no cards saved. Add one to get started!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 16,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            const Text(
              'My Saved Cards',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2C3E50),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                itemCount: _savedCards.length,
                itemBuilder: (context, index) {
                  return _buildSavedCardItem(_savedCards[index]);
                },
              ),
            ),
          ],
          const SizedBox(height: 16),
          // ✅ Add Card button at bottom
          Center(
            child: ElevatedButton.icon(
              onPressed: () async {
                final newCard = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AddCardPage(),
                  ),
                );
                if (newCard != null && newCard is SavedCard) {
                  _fetchSavedCards(); // Refresh after adding
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Card added successfully!')),
                  );
                }
              },
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text(
                'Add a New Card',
                style: TextStyle(color: Colors.white),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF110580),
                padding:
                const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.0),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _fetchSavedCards();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: scaffoldKey,
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: const CustomAppBar(),
      body: SafeArea(
        top: true,
        child: _buildBody(),
      ),
    );
  }
}
