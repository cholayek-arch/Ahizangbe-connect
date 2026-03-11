import 'package:flutter/material.dart';

import 'styles.dart';
import 'market_note.dart';
import 'noted_price.dart';
import 'l10n.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen>
    with SingleTickerProviderStateMixin {

  late TabController _tabController;

  final List<MarketNote> _notes = [];
  final List<NotedPrice> _prices = [];
  final User? _user = FirebaseAuth.instance.currentUser;

  // Contrôleurs pour le formulaire d'ajout
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _itemsController = TextEditingController();
  
  // Contrôleurs pour les prix relevés
  final TextEditingController _priceItemController = TextEditingController();
  final TextEditingController _priceValueController = TextEditingController();

  bool _isSaving = false;

  bool isTablet(BuildContext context) =>
      MediaQuery.of(context).size.width >= 600;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {}); // Rebuild to change FAB and forms
      }
    });
    _loadNotesAndPrices();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _titleController.dispose();
    _itemsController.dispose();
    _priceItemController.dispose();
    _priceValueController.dispose();
    super.dispose();
  }

  // ── PERSISTANCE ──────────────────────────────────────────────

  Future<void> _loadNotesAndPrices() async {
    if (_user == null) return;
    
    // Notes
    final snapshotNotes = await FirebaseFirestore.instance
        .collection('users')
        .doc(_user.uid)
        .collection('notes')
        .orderBy('createdAt', descending: true)
        .get();

    // Prices
    final snapshotPrices = await FirebaseFirestore.instance
        .collection('users')
        .doc(_user.uid)
        .collection('noted_prices')
        .orderBy('createdAt', descending: true)
        .get();

    setState(() {
      _notes.clear();
      for (var doc in snapshotNotes.docs) {
        _notes.add(MarketNote.fromJson({...doc.data(), 'id': doc.id}));
      }
      
      _prices.clear();
      for (var doc in snapshotPrices.docs) {
        _prices.add(NotedPrice.fromJson({...doc.data(), 'id': doc.id}));
      }
    });
  }



  // ── ACTIONS ──────────────────────────────────────────────────

  Future<void> _addNote() async {
    final title = _titleController.text.trim();
    final itemsText = _itemsController.text.trim();

    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(L10n.of(context).translate('enter_title_error'))),
      );
      return;
    }

    if (_user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Vous devez être connecté pour enregistrer des notes.")),
      );
      return;
    }

    setState(() => _isSaving = true);

    final noteData = {
      'title': title,
      'items': itemsText.isEmpty
          ? []
          : itemsText.split(',').map((s) => s.trim()).toList(),
      'createdAt': FieldValue.serverTimestamp(),
      'marketName': 'Marché Général',
    };

    try {
      final docRef = await FirebaseFirestore.instance
          .collection('users')
          .doc(_user.uid)
          .collection('notes')
          .add(noteData);

      final newNote = MarketNote(
        id: docRef.id,
        title: title,
        items: itemsText.isEmpty
            ? []
            : itemsText.split(',').map((s) => s.trim()).toList(),
        createdAt: DateTime.now(),
      );

      setState(() {
        _notes.insert(0, newNote);
        _titleController.clear();
        _itemsController.clear();
        _isSaving = false;
      });
    } catch (e) {
      setState(() => _isSaving = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Erreur lors de l'enregistrement : $e")),
        );
      }
    }
  }

  Future<void> _addPrice() async {
    final itemName = _priceItemController.text.trim();
    final priceValue = double.tryParse(_priceValueController.text.trim().replaceAll(',', '.'));

    if (itemName.isEmpty || priceValue == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Veuillez entrer un article et un prix valide.")),
      );
      return;
    }

    if (_user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Vous devez être connecté pour enregistrer un prix.")),
      );
      return;
    }

    setState(() => _isSaving = true);

    final priceData = {
      'itemName': itemName,
      'price': priceValue,
      'unit': 'Unité',
      'createdAt': FieldValue.serverTimestamp(),
      'marketName': 'Marché Général',
    };

    try {
      final docRef = await FirebaseFirestore.instance
          .collection('users')
          .doc(_user.uid)
          .collection('noted_prices')
          .add(priceData);

      final newPrice = NotedPrice(
        id: docRef.id,
        itemName: itemName,
        price: priceValue,
        unit: 'Unité',
        createdAt: DateTime.now(),
      );

      setState(() {
        _prices.insert(0, newPrice);
        _priceItemController.clear();
        _priceValueController.clear();
        _isSaving = false;
      });
    } catch (e) {
      setState(() => _isSaving = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Erreur lors de l'enregistrement : $e")),
        );
      }
    }
  }

  Future<void> _archiveNote(String id, bool archive) async {
    if (_user == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_user.uid)
          .collection('notes')
          .doc(id)
          .update({'isArchived': archive});
          
      // Local update instead of reloading
      setState(() {
        final index = _notes.indexWhere((n) => n.id == id);
        if (index != -1) {
          final old = _notes[index];
          _notes[index] = MarketNote(
            id: old.id,
            title: old.title,
            items: old.items,
            createdAt: old.createdAt,
            marketName: old.marketName,
            isArchived: archive,
          );
        }
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(content: Text(archive ? "Note archivée." : "Note désarchivée.")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Erreur lors de l'archivage.")),
        );
      }
    }
  }

  Future<void> _confirmDeleteNote(String id) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          backgroundColor: AppColors.surface(context),
          title: Text("Supprimer la note ?", style: AppStyles.h2(context)),
          content: Text("Cette action est irréversible. Voulez-vous vraiment supprimer cette note ?", style: AppStyles.body(context)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text("Annuler", style: TextStyle(color: AppColors.textLight(context))),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade400, foregroundColor: Colors.white, elevation: 0),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text("Supprimer"),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      _deleteNote(id);
    } else {
      // Refresh to put the dismissible item back
      setState(() {});
    }
  }

  Future<void> _deleteNote(String id) async {
    if (_user == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_user.uid)
          .collection('notes')
          .doc(id)
          .delete();
          
      setState(() => _notes.removeWhere((n) => n.id == id));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Erreur lors de la suppression.")),
        );
      }
    }
  }

  Future<void> _archivePrice(String id, bool archive) async {
    if (_user == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_user.uid)
          .collection('noted_prices')
          .doc(id)
          .update({'isArchived': archive});
          
      setState(() {
        final index = _prices.indexWhere((p) => p.id == id);
        if (index != -1) {
          final old = _prices[index];
          _prices[index] = NotedPrice(
            id: old.id,
            itemName: old.itemName,
            price: old.price,
            unit: old.unit,
            createdAt: old.createdAt,
            marketName: old.marketName,
            isArchived: archive,
          );
        }
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(content: Text(archive ? "Prix archivé." : "Prix désarchivé.")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Erreur lors de l'archivage du prix.")),
        );
      }
    }
  }

  Future<void> _confirmDeletePrice(String id) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          backgroundColor: AppColors.surface(context),
          title: Text("Supprimer le prix ?", style: AppStyles.h2(context)),
          content: Text("Cette action est irréversible. Voulez-vous vraiment supprimer ce prix relevé ?", style: AppStyles.body(context)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text("Annuler", style: TextStyle(color: AppColors.textLight(context))),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade400, foregroundColor: Colors.white, elevation: 0),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text("Supprimer"),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      _deletePrice(id);
    } else {
      setState(() {});
    }
  }

  Future<void> _deletePrice(String id) async {
    if (_user == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_user.uid)
          .collection('noted_prices')
          .doc(id)
          .delete();
          
      setState(() => _prices.removeWhere((p) => p.id == id));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Erreur lors de la suppression du prix.")),
        );
      }
    }
  }

  // ── BUILD ─────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {

    final tablet = isTablet(context);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,

      floatingActionButton: _buildFab(),

      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),

            child: Column(
              children: [

                _buildHeader(tablet),
                _buildInputSection(tablet),

                const SizedBox(height: 28),

                /// Sticky TabBar
                Container(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  child: TabBar(
                    controller: _tabController,
                    labelColor: Theme.of(context).colorScheme.primary,
                    unselectedLabelColor: Colors.grey,
                    indicatorColor: Theme.of(context).colorScheme.primary,
                    tabs: [
                      Tab(text: L10n.of(context).translate('shopping_lists_tab')),
                      Tab(text: L10n.of(context).translate('noted_prices_tab')),
                      Tab(text: L10n.of(context).translate('archives_tab')),
                    ],
                  ),
                ),

                /// Tab Views
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildNotesList(archived: false),
                      _buildPricesList(),
                      _buildArchiveList(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// ================= HEADER =================

  Widget _buildHeader(bool tablet) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          tablet ? 60 : 24,
          24,
          tablet ? 60 : 24,
          32,
      ),

      child: Row(
        children: [

          Container(
            width: tablet ? 54 : 46,
            height: tablet ? 54 : 46,

            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF10B981), Color(0xFF059669)],
              ),
              borderRadius: BorderRadius.circular(14),
            ),

            child: const Icon(Icons.edit_note, color: Colors.white),
          ),

          const SizedBox(width: 14),

          Text(
            L10n.of(context).translate('notes_title'),
            style: TextStyle(
              fontSize: tablet ? 30 : 26,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  /// ================= INPUT SECTION =================

  Widget _buildInputSection(bool tablet) {
    // Determine which form to show based on the active tab
    final isNotesTab = _tabController.index == 0 || _tabController.index == 2;
    // Archive tab (2) doesn't strictly need an input, but keeping note input for simplicity if they want to add an archive directly (though unlikely). 
    // We'll just hide the input on the Archive tab to be cleaner.
    if (_tabController.index == 2) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: tablet ? 60 : 24),

      child: Container(
        padding: const EdgeInsets.all(24),

        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(32),
        ),

        child: Column(
          children: [
             if (isNotesTab) ...[
                TextField(
                  controller: _titleController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: L10n.of(context).translate('list_title_hint'),
                    border: InputBorder.none,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _itemsController,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: L10n.of(context).translate('add_items_hint'),
                    border: InputBorder.none,
                  ),
                ),
             ] else ...[
                TextField(
                  controller: _priceItemController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: "Nom de l'article (ex: Tomates)",
                    border: InputBorder.none,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _priceValueController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    hintText: "Prix (ex: 500)",
                    border: InputBorder.none,
                  ),
                ),
             ],

            const SizedBox(height: 24),

            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : (isNotesTab ? _addNote : _addPrice),
                icon: _isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add),
                label: Text(
                  L10n.of(context).translate('save_button'),
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.onPrimary),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }

  /// ================= NOTES LIST =================

  Widget _buildArchiveList() {
    final archivedNotes = _notes.where((n) => n.isArchived).toList();
    final archivedPrices = _prices.where((p) => p.isArchived).toList();

    if (archivedNotes.isEmpty && archivedPrices.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.archive_outlined, size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            const Text("Aucune archive", style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: ListView(
        physics: const BouncingScrollPhysics(),
        children: [
          if (archivedNotes.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text(L10n.of(context).translate('shopping_lists_tab').toUpperCase(),
                  style: AppStyles.body(context).copyWith(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.accentSage)),
            ),
            ...archivedNotes.map((note) => _buildNoteCard(context, note)),
          ],
          if (archivedPrices.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text(L10n.of(context).translate('noted_prices_tab').toUpperCase(),
                  style: AppStyles.body(context).copyWith(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.accentSage)),
            ),
            ...archivedPrices.map((price) => _buildPriceCard(context, price)),
          ],
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildNotesList({required bool archived}) {
    final displayedNotes = _notes.where((n) => n.isArchived == archived).toList();

    if (displayedNotes.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(archived ? Icons.archive_outlined : Icons.note_add_outlined, size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            Text(archived ? "Aucune archive" : L10n.of(context).translate('no_lists'),
                style: const TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),

      child: ListView.builder(
        physics: const BouncingScrollPhysics(),
        itemCount: displayedNotes.length,

        itemBuilder: (context, index) {
          return _buildNoteCard(context, displayedNotes[index]);
        },
      ),
    );
  }

  /// ================= PRICES LIST =================

  Widget _buildPricesList() {
    final displayedPrices = _prices.where((p) => !p.isArchived).toList();

    if (displayedPrices.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.price_change_outlined, size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            const Text("Aucun prix relevé", style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),

      child: ListView.builder(
        physics: const BouncingScrollPhysics(),
        itemCount: displayedPrices.length,

        itemBuilder: (context, index) {
          return _buildPriceCard(context, displayedPrices[index]);
        },
      ),
    );
  }

  /// ================= NOTE CARD =================

  Widget _buildNoteCard(BuildContext context, MarketNote note) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dismissible(
      key: Key(note.id),
      direction: note.isArchived ? DismissDirection.horizontal : DismissDirection.endToStart,
      background: note.isArchived 
        ? Container(
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.only(left: 24),
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(color: AppColors.accentSage, borderRadius: BorderRadius.circular(28)),
            child: const Icon(Icons.unarchive_rounded, color: Colors.white),
          )
        : Container(), // Empty background if not archived
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        margin: const EdgeInsets.only(bottom: 20),
        decoration: BoxDecoration(
          color: note.isArchived ? Colors.red.shade400 : AppColors.accentAmber,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Icon(note.isArchived ? Icons.delete_forever_rounded : Icons.archive_rounded, color: Colors.white),
      ),
      confirmDismiss: (direction) async {
        if (note.isArchived && direction == DismissDirection.endToStart) {
          _confirmDeleteNote(note.id);
          return false; // Let the confirmation dialog handle it
        }
        return true;
      },
      onDismissed: (direction) {
        if (note.isArchived) {
           if (direction == DismissDirection.startToEnd) {
             _archiveNote(note.id, false);
           }
        } else {
           _archiveNote(note.id, true);
        }
      },
      child: TweenAnimationBuilder(
        duration: const Duration(milliseconds: 350),
        tween: Tween(begin: 0.96, end: 1.0),

        builder: (context, scale, child) =>
            Transform.scale(scale: scale, child: child),

        child: Container(
          margin: const EdgeInsets.only(bottom: 20),
          padding: const EdgeInsets.all(22),

          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(28),

            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),

          child: Row(
            children: [

              Container(
                width: 52,
                height: 52,

                decoration: BoxDecoration(
                  color: isDark
                          ? AppColors.accentSage.withValues(alpha: 0.15)
                          : AppColors.accentSage.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(18),
                ),

                child: const Icon(
                  Icons.shopping_basket_rounded,
                  color: AppColors.accentSage,
                ),
              ),

              const SizedBox(width: 18),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [

                    Text(
                      note.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      note.items.isEmpty
                          ? L10n.of(context).translate('no_articles')
                          : note.items.join(', '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Theme.of(context).hintColor,
                      ),
                    ),
                  ],
                ),
              ),

              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _formatDate(note.createdAt),
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).hintColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Icon(Icons.chevron_left_rounded,
                      size: 16, color: Theme.of(context).hintColor),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// ================= PRICE CARD =================

  Widget _buildPriceCard(BuildContext context, NotedPrice price) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dismissible(
      key: Key(price.id),
      direction: price.isArchived ? DismissDirection.horizontal : DismissDirection.endToStart,
      background: price.isArchived 
        ? Container(
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.only(left: 24),
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(color: AppColors.accentSage, borderRadius: BorderRadius.circular(28)),
            child: const Icon(Icons.unarchive_rounded, color: Colors.white),
          )
        : Container(),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        margin: const EdgeInsets.only(bottom: 20),
        decoration: BoxDecoration(
          color: price.isArchived ? Colors.red.shade400 : AppColors.accentAmber,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Icon(price.isArchived ? Icons.delete_forever_rounded : Icons.archive_rounded, color: Colors.white),
      ),
      confirmDismiss: (direction) async {
        if (price.isArchived && direction == DismissDirection.endToStart) {
          _confirmDeletePrice(price.id);
          return false;
        }
        return true;
      },
      onDismissed: (direction) {
        if (price.isArchived) {
           if (direction == DismissDirection.startToEnd) {
             _archivePrice(price.id, false);
           }
        } else {
           _archivePrice(price.id, true);
        }
      },
      child: TweenAnimationBuilder(
        duration: const Duration(milliseconds: 350),
        tween: Tween(begin: 0.96, end: 1.0),

        builder: (context, scale, child) => Transform.scale(scale: scale, child: child),

        child: Container(
          margin: const EdgeInsets.only(bottom: 20),
          padding: const EdgeInsets.all(22),

          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(28),

            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),

          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,

                decoration: BoxDecoration(
                  color: isDark ? Colors.amber.shade700.withValues(alpha: 0.15) : Colors.amber.shade700.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(18),
                ),

                child: Icon(Icons.local_offer_rounded, color: Colors.amber.shade700),
              ),

              const SizedBox(width: 18),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      price.itemName,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "${price.price.toStringAsFixed(0)} FCFA / ${price.unit}",
                      style: TextStyle(fontWeight: FontWeight.w600, color: Colors.amber.shade700),
                    ),
                  ],
                ),
              ),

              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _formatDate(price.createdAt),
                    style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor),
                  ),
                  const SizedBox(height: 4),
                  Icon(Icons.chevron_left_rounded, size: 16, color: Theme.of(context).hintColor),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt).inDays;
    if (diff == 0) return L10n.of(context).translate('today');
    if (diff == 1) return L10n.of(context).translate('yesterday');
    return "${dt.day}/${dt.month}";
  }

  Widget _buildFab() {
    if (_tabController.index == 2) return const SizedBox.shrink(); // Hide in archives

    final isNotesTab = _tabController.index == 0;

    return FloatingActionButton(
      onPressed: () {
        if (isNotesTab) {
          _titleController.selection = TextSelection.fromPosition(TextPosition(offset: _titleController.text.length));
        } else {
          _priceItemController.selection = TextSelection.fromPosition(TextPosition(offset: _priceItemController.text.length));
        }
        FocusScope.of(context).requestFocus(FocusNode());
      },
      backgroundColor: Theme.of(context).colorScheme.primary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: const Icon(Icons.add, size: 32),
    );
  }
}
