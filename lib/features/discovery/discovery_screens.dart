import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/state.dart';
import '../../app/theme.dart';
import '../../core/errors.dart';
import '../../core/format.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';

/// الشاشة الرئيسية.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<_HomeData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_HomeData> _load() async {
    final api = AppScope.read(context).api;
    final gov = AppScope.read(context).governorateId;
    final results = await Future.wait([
      api.stores(governorateId: gov, limit: 12),
      api.offers(limit: 8),
      api.categories(),
      api.governorates(),
    ]);
    return _HomeData(
      stores: results[0] as List<Store>,
      offers: results[1] as List<Offer>,
      categories: results[2] as List<Category>,
      governorates: results[3] as List<Governorate>,
    );
  }

  Future<void> _refresh() async {
    setState(() => _future = _load());
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: FutureBuilder<_HomeData>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const LoadingList(count: 5, height: 120);
              }
              if (snap.hasError) {
                return ErrorView(message: AppError.from(snap.error!).message, onRetry: _refresh);
              }
              final data = snap.data!;
              final govName = data.governorates
                  .where((g) => g.id == state.governorateId)
                  .map((g) => g.nameAr)
                  .firstOrNull;
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  _Header(name: state.profile?.fullName, govName: govName, onGov: () => _pickGovernorate(data.governorates)),
                  const SizedBox(height: 20),
                  _SearchBar(onTap: () => context.push('/search')),
                  const SizedBox(height: 22),
                  if (data.categories.isNotEmpty) ...[
                    const SectionTitle('الفئات'),
                    SizedBox(
                      height: 92,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: data.categories.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 10),
                        itemBuilder: (_, i) {
                          final c = data.categories[i];
                          return InkWell(
                            onTap: () => context.push('/stores?category=${c.id}'),
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              width: 84,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: Theme.of(context).cardTheme.color,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Theme.of(context).dividerTheme.color ?? Colors.transparent),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(_categoryIcon(c.icon), size: 24, color: Theme.of(context).colorScheme.primary),
                                  const SizedBox(height: 8),
                                  Text(
                                    c.nameAr,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 22),
                  ],
                  if (data.offers.isNotEmpty) ...[
                    SectionTitle('عروض كاش باك مميزة', action: 'عرض الكل', onAction: () => context.push('/offers')),
                    SizedBox(
                      height: 168,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: data.offers.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (_, i) => _OfferCard(offer: data.offers[i]),
                      ),
                    ),
                    const SizedBox(height: 22),
                  ],
                  SectionTitle('الأقرب إليك', action: 'الكل', onAction: () => context.push('/stores')),
                  if (data.stores.isEmpty)
                    const EmptyState(
                      icon: Icons.storefront_outlined,
                      title: 'لا توجد متاجر قريبة',
                      message: 'ما لقينا متاجر نشطة في محافظتك حاليًا. جرّب محافظة ثانية.',
                    )
                  else
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: data.stores.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 0.78,
                      ),
                      itemBuilder: (_, i) {
                        final s = data.stores[i];
                        return StoreCard(
                          store: s,
                          compact: true,
                          isFavorite: state.favorites.contains(s.id),
                          onFavorite: () => _toggleFav(s.id),
                          onTap: () => context.push('/store/${s.id}'),
                        );
                      },
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _toggleFav(String id) async {
    try {
      await AppScope.read(context).toggleFavorite(id);
    } catch (e) {
      if (mounted) toast(context, AppError.from(e).message, error: true);
    }
  }

  Future<void> _pickGovernorate(List<Governorate> list) async {
    final state = AppScope.read(context);
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (_) => ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Text('اختر المحافظة', style: Theme.of(context).textTheme.titleMedium),
          ),
          for (final g in list)
            ListTile(
              title: Text(g.nameAr),
              trailing: g.id == state.governorateId ? const Icon(Icons.check_rounded) : null,
              onTap: () => Navigator.pop(context, g.id),
            ),
        ],
      ),
    );
    if (picked != null) {
      await state.setGovernorate(picked);
      await _refresh();
    }
  }

  IconData _categoryIcon(String? icon) => switch (icon) {
        'restaurant' || 'food' => Icons.restaurant_rounded,
        'pharmacy' || 'health' => Icons.local_pharmacy_rounded,
        'clothes' || 'fashion' => Icons.checkroom_rounded,
        'electronics' => Icons.devices_rounded,
        'supermarket' || 'grocery' => Icons.local_grocery_store_rounded,
        'cafe' => Icons.local_cafe_rounded,
        'beauty' => Icons.spa_rounded,
        'car' => Icons.directions_car_rounded,
        _ => Icons.storefront_rounded,
      };
}

class _HomeData {
  _HomeData({required this.stores, required this.offers, required this.categories, required this.governorates});
  final List<Store> stores;
  final List<Offer> offers;
  final List<Category> categories;
  final List<Governorate> governorates;
}

class _Header extends StatelessWidget {
  const _Header({this.name, this.govName, this.onGov});
  final String? name;
  final String? govName;
  final VoidCallback? onGov;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'أهلًا بك،',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.7),
                    ),
              ),
              Text(
                (name ?? 'صديقنا').split(' ').first,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
        InkWell(
          onTap: onGov,
          borderRadius: BorderRadius.circular(30),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Theme.of(context).dividerTheme.color ?? Colors.transparent),
            ),
            child: Row(
              children: [
                const Icon(Icons.location_on_rounded, size: 16, color: AppColors.brand),
                const SizedBox(width: 5),
                Text(
                  govName ?? 'اختر المحافظة',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const Icon(Icons.expand_more_rounded, size: 16),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Theme.of(context).dividerTheme.color ?? Colors.transparent),
        ),
        child: Row(
          children: [
            Icon(Icons.search_rounded, size: 20, color: Theme.of(context).textTheme.bodySmall?.color),
            const SizedBox(width: 10),
            Text(
              'ابحث عن متجر، نوع، منطقة، أو عرض',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.6),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.offer});
  final Offer offer;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.push('/store/${offer.storeId}'),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: 240,
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Theme.of(context).dividerTheme.color ?? Colors.transparent),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                NetImage(url: offer.imageUrl ?? offer.store?.coverUrl, height: 92, width: double.infinity, radius: 0),
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.circular(30)),
                    child: Text(
                      Fmt.percent(offer.cashbackPercent),
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    offer.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    offer.store?.name ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.6),
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// قائمة المتاجر.
class StoresScreen extends StatefulWidget {
  const StoresScreen({super.key, this.categoryId});
  final String? categoryId;

  @override
  State<StoresScreen> createState() => _StoresScreenState();
}

class _StoresScreenState extends State<StoresScreen> {
  late Future<List<Store>> _future;
  String _sort = 'near';

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<Store>> _load() async {
    final state = AppScope.read(context);
    final list = await state.api.stores(governorateId: state.governorateId, categoryId: widget.categoryId);
    final copy = [...list];
    switch (_sort) {
      case 'cashback':
        copy.sort((a, b) => b.cashbackPercent.compareTo(a.cashbackPercent));
      case 'rating':
        copy.sort((a, b) => b.ratingAvg.compareTo(a.ratingAvg));
      case 'new':
        copy.sort((a, b) => (b.createdAt ?? DateTime(2000)).compareTo(a.createdAt ?? DateTime(2000)));
    }
    return copy;
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('المتاجر')),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final e in const [
                  ('near', 'الأقرب'),
                  ('cashback', 'الأعلى كاش باك'),
                  ('rating', 'الأعلى تقييمًا'),
                  ('new', 'الأحدث'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      label: Text(e.$2),
                      selected: _sort == e.$1,
                      onSelected: (_) {
                        setState(() {
                          _sort = e.$1;
                          _future = _load();
                        });
                      },
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Store>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) return const LoadingList();
                if (snap.hasError) {
                  return ErrorView(
                    message: AppError.from(snap.error!).message,
                    onRetry: () => setState(() => _future = _load()),
                  );
                }
                final list = snap.data!;
                if (list.isEmpty) {
                  return const EmptyState(
                    icon: Icons.storefront_outlined,
                    title: 'لا توجد متاجر',
                    message: 'ما في متاجر مطابقة للفلتر الحالي.',
                  );
                }
                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.78,
                  ),
                  itemBuilder: (_, i) {
                    final s = list[i];
                    return StoreCard(
                      store: s,
                      compact: true,
                      isFavorite: state.favorites.contains(s.id),
                      onFavorite: () => state.toggleFavorite(s.id).catchError((_) {}),
                      onTap: () => context.push('/store/${s.id}'),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// البحث.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  Future<List<Store>>? _future;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _search(String q) {
    if (q.trim().isEmpty) {
      setState(() => _future = null);
      return;
    }
    setState(() => _future = AppScope.read(context).api.stores(search: q));
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onSubmitted: _search,
          onChanged: (v) {
            if (v.isEmpty) _search('');
          },
          decoration: const InputDecoration(
            hintText: 'اكتب اسم المتجر أو الفئة',
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
            contentPadding: EdgeInsets.zero,
          ),
        ),
        actions: [
          IconButton(onPressed: () => _search(_controller.text), icon: const Icon(Icons.search_rounded)),
        ],
      ),
      body: _future == null
          ? const EmptyState(
              icon: Icons.search_rounded,
              title: 'اكتب للبحث عن متجر',
              message: 'ابحث بالاسم أو الفئة أو المنطقة.',
            )
          : FutureBuilder<List<Store>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) return const LoadingList();
                if (snap.hasError) return ErrorView(message: AppError.from(snap.error!).message);
                final list = snap.data!;
                if (list.isEmpty) {
                  return const EmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'لا توجد نتائج',
                    message: 'ما لقينا شي بهذا الاسم. جرّب كلمة ثانية.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final s = list[i];
                    return AppCard(
                      onTap: () => context.push('/store/${s.id}'),
                      padding: const EdgeInsets.all(10),
                      child: Row(
                        children: [
                          NetImage(url: s.logoUrl ?? s.coverUrl, width: 56, height: 56, radius: 12),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(s.name, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                                const SizedBox(height: 3),
                                Text(
                                  '${Fmt.percent(s.cashbackPercent)} كاش باك • ${s.address ?? ''}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.65),
                                      ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => state.toggleFavorite(s.id).catchError((_) {}),
                            icon: Icon(
                              state.favorites.contains(s.id) ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                              color: state.favorites.contains(s.id) ? AppColors.danger : null,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}

/// تفاصيل المتجر.
class StoreDetailsScreen extends StatefulWidget {
  const StoreDetailsScreen({super.key, required this.storeId});
  final String storeId;

  @override
  State<StoreDetailsScreen> createState() => _StoreDetailsScreenState();
}

class _StoreDetailsScreenState extends State<StoreDetailsScreen> {
  late Future<(Store?, List<Review>, List<Offer>)> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<(Store?, List<Review>, List<Offer>)> _load() async {
    final api = AppScope.read(context).api;
    final results = await Future.wait([
      api.store(widget.storeId),
      api.storeReviews(widget.storeId),
      api.offers(limit: 20),
    ]);
    final offers = (results[2] as List<Offer>).where((o) => o.storeId == widget.storeId).toList();
    return (results[0] as Store?, results[1] as List<Review>, offers);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      body: FutureBuilder<(Store?, List<Review>, List<Offer>)>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Scaffold(
              appBar: AppBar(),
              body: ErrorView(message: AppError.from(snap.error!).message),
            );
          }
          final (store, reviews, offers) = snap.data!;
          if (store == null) {
            return Scaffold(
              appBar: AppBar(),
              body: const EmptyState(icon: Icons.storefront_outlined, title: 'المتجر غير موجود'),
            );
          }
          final fav = state.favorites.contains(store.id);
          return CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 200,
                pinned: true,
                leading: IconButton(
                  onPressed: () => context.pop(),
                  icon: const Icon(Icons.arrow_forward_rounded),
                ),
                actions: [
                  IconButton(
                    onPressed: () => state.toggleFavorite(store.id).catchError((_) {}),
                    icon: Icon(fav ? Icons.favorite_rounded : Icons.favorite_border_rounded),
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: NetImage(url: store.coverUrl ?? store.logoUrl, width: double.infinity, radius: 0),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    Row(
                      children: [
                        NetImage(url: store.logoUrl, width: 60, height: 60, radius: 16),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(store.name, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.star_rounded, size: 15, color: AppColors.gold),
                                  const SizedBox(width: 3),
                                  Text(
                                    store.ratingCount == 0 ? 'جديد' : '${store.ratingAvg.toStringAsFixed(1)} (${store.ratingCount})',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                  const SizedBox(width: 10),
                                  StatusChip(store.isActive ? 'مفتوح الآن' : 'مغلق',
                                      color: store.isActive ? AppColors.success : AppColors.danger),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [AppColors.brand, AppColors.brandDark]),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('احصل على', style: TextStyle(color: Colors.white70, fontSize: 12)),
                              Text(
                                Fmt.percent(store.cashbackPercent),
                                style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900),
                              ),
                              const Text('كاش باك', style: TextStyle(color: Colors.white70, fontSize: 12)),
                            ],
                          ),
                          const Spacer(),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('الحد الأدنى للفاتورة', style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 11)),
                              Text(Fmt.money(store.minInvoiceAmount),
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                              const SizedBox(height: 6),
                              Text(
                                store.maxCashbackAmount == null
                                    ? '• بدون حد أقصى'
                                    : '• الحد الأقصى ${Fmt.money(store.maxCashbackAmount)}',
                                style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 11),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => context.push('/invoice/new?store=${store.id}'),
                            icon: const Icon(Icons.receipt_long_rounded, size: 18),
                            label: const Text('رفع فاتورة'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        if (store.phone != null)
                          OutlinedButton(
                            onPressed: () {},
                            style: OutlinedButton.styleFrom(minimumSize: const Size(56, 52)),
                            child: const Icon(Icons.call_rounded, size: 20),
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    if (store.description != null && store.description!.isNotEmpty) ...[
                      const SectionTitle('عن المتجر'),
                      Text(store.description!, style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.7)),
                      const SizedBox(height: 20),
                    ],
                    if (store.address != null) ...[
                      const SectionTitle('الموقع'),
                      AppCard(
                        child: Row(
                          children: [
                            const Icon(Icons.location_on_rounded, color: AppColors.brand),
                            const SizedBox(width: 10),
                            Expanded(child: Text(store.address!)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                    if (offers.isNotEmpty) ...[
                      const SectionTitle('العروض النشطة'),
                      for (final o in offers)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: AppCard(
                            child: Row(
                              children: [
                                NetImage(url: o.imageUrl, width: 52, height: 52, radius: 12),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(o.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                                      if (o.description != null)
                                        Text(
                                          o.description!,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context).textTheme.bodySmall,
                                        ),
                                    ],
                                  ),
                                ),
                                StatusChip(Fmt.percent(o.cashbackPercent), color: AppColors.gold),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),
                    ],
                    SectionTitle('التقييمات (${reviews.length})'),
                    if (reviews.isEmpty)
                      AppCard(
                        child: Column(
                          children: [
                            const Icon(Icons.rate_review_outlined, size: 28, color: AppColors.gold),
                            const SizedBox(height: 8),
                            const Text('لا توجد تقييمات بعد'),
                            const SizedBox(height: 4),
                            Text(
                              'كن أول من يقيّم هذا المتجر بعد رفع فاتورة.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      )
                    else
                      for (final r in reviews)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: AppCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    AppAvatar(name: r.isAnonymous ? 'مستخدم مخفي' : r.customerName, size: 34),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            r.isAnonymous ? 'مستخدم مخفي' : (r.customerName ?? 'عميل'),
                                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                          ),
                                          Stars(rating: r.rating, size: 13),
                                        ],
                                      ),
                                    ),
                                    Text(Fmt.ago(r.createdAt), style: Theme.of(context).textTheme.bodySmall),
                                  ],
                                ),
                                if (r.comment != null && r.comment!.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Text(r.comment!),
                                ],
                                if (r.merchantReply != null) ...[
                                  const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).colorScheme.primary.withOpacity(0.06),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text('رد المتجر', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                                        const SizedBox(height: 3),
                                        Text(r.merchantReply!, style: Theme.of(context).textTheme.bodySmall),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                    const SizedBox(height: 30),
                  ]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// العروض.
class OffersScreen extends StatefulWidget {
  const OffersScreen({super.key});

  @override
  State<OffersScreen> createState() => _OffersScreenState();
}

class _OffersScreenState extends State<OffersScreen> {
  late Future<List<Offer>> _future;

  @override
  void initState() {
    super.initState();
    _future = AppScope.read(context).api.offers();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('العروض')),
      body: FutureBuilder<List<Offer>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const LoadingList();
          if (snap.hasError) return ErrorView(message: AppError.from(snap.error!).message);
          final list = snap.data!;
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.local_offer_outlined,
              title: 'لا توجد عروض',
              message: 'ما في عروض مطابقة حاليًا.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) {
              final o = list[i];
              return AppCard(
                onTap: () => context.push('/store/${o.storeId}'),
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Stack(
                      children: [
                        NetImage(url: o.imageUrl ?? o.store?.coverUrl, height: 140, width: double.infinity, radius: 0),
                        Positioned(
                          top: 10,
                          left: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.circular(30)),
                            child: Text(
                              Fmt.percent(o.cashbackPercent),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(o.title, style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 4),
                          Text(
                            o.store?.name ?? '',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.65),
                                ),
                          ),
                          if (o.endsAt != null) ...[
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(Icons.schedule_rounded, size: 14, color: AppColors.warning),
                                const SizedBox(width: 4),
                                Text('ينتهي بعد ${Fmt.date(o.endsAt)}', style: Theme.of(context).textTheme.bodySmall),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// المفضلة.
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  late Future<List<Store>> _future;

  @override
  void initState() {
    super.initState();
    _future = AppScope.read(context).api.favorites();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('المفضلة')),
      body: FutureBuilder<List<Store>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const LoadingList();
          if (snap.hasError) return ErrorView(message: AppError.from(snap.error!).message);
          final list = snap.data!;
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.favorite_border_rounded,
              title: 'لا توجد متاجر مفضلة',
              message: 'أضف المتاجر التي تحبها لتجدها بسرعة.',
            );
          }
          return GridView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.78,
            ),
            itemBuilder: (_, i) {
              final s = list[i];
              return StoreCard(
                store: s,
                compact: true,
                isFavorite: state.favorites.contains(s.id),
                onFavorite: () async {
                  await state.toggleFavorite(s.id);
                  if (mounted) setState(() => _future = state.api.favorites());
                },
                onTap: () => context.push('/store/${s.id}'),
              );
            },
          );
        },
      ),
    );
  }
}
