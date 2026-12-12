import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:just_lost_and_found/features/posts/widgets/explore_post_card.dart';
import 'package:just_lost_and_found/features/posts/widgets/location_selection_sheet.dart';
import 'package:just_lost_and_found/helpers/explore_options.dart';
import 'package:just_lost_and_found/services/theme_manager.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ExplorePage extends StatefulWidget {
  final String postStatus;
  const ExplorePage({Key? key, this.postStatus = 'All'}) : super(key: key);

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    loadPosts();
    _focusNode.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant ExplorePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.postStatus != widget.postStatus) {
      applyFilters();
    }
  }

  final TextEditingController searchController = TextEditingController();

  bool isLoading = false;

  List<Map<String, dynamic>> allPosts = [];
  List<Map<String, dynamic>> filteredPosts = [];

  Future<void> loadPosts() async {
    setState(() {
      isLoading = true;
    });

    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('posts')
          .where("isResolved", isEqualTo: false)
          .get();

      allPosts = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['docId'] = doc.id;
        return data;
      }).toList();

      allPosts.sort((a, b) {
        final tA = a['createdAt'] as Timestamp?;
        final tB = b['createdAt'] as Timestamp?;
        if (tA == null && tB == null) return 0;
        if (tA == null) return 1;
        if (tB == null) return -1;
        return tB.compareTo(tA);
      });

      applyFilters();
    } catch (e) {
      debugPrint("Error loading explore posts: $e");
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Widget _buildSearch() {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SizedBox(
        height: 50,
        child: TextField(
          cursorColor: ThemeManager.secondary,
          controller: searchController,
          focusNode: _focusNode,
          onChanged: (value) {
            applyFilters();
            selectedLocationFilter = null;
            selectedCategory = 0;
          },
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: theme.cardColor,
            hintText: "explore_page.search_hint".tr(),
            hintStyle: const TextStyle(fontSize: 15, color: ThemeManager.mutedText),
            prefixIcon: const Icon(Icons.search, color: ThemeManager.primary, size: 25),
            suffixIcon: searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, color: ThemeManager.mutedText),
                    onPressed: () {
                      searchController.clear();
                      applyFilters();
                    },
                  )
                : null,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(17),
              borderSide: BorderSide(color: ThemeManager.mutedText.withOpacity(0.2)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(17),
              borderSide: BorderSide(color: ThemeManager.mutedText.withOpacity(0.2)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(17),
              borderSide: const BorderSide(
                color: ThemeManager.secondary,
                width: 1.8,
              ),
            ),
          ),
        ),
      ),
    );
  }

  String selectedType = "Categories";
  int selectedCategory = 0;

  String? selectedLocationFilter;

  void applyFilters() {
    final selectedCategoryName = Categories.filterCategories[selectedCategory];
    final query = searchController.text.trim().toLowerCase();

    final bool isSearching = query.isNotEmpty;
    final bool isFilteringByLocation = selectedLocationFilter != null;

    final results = allPosts.where((post) {
      final currentUserId = FirebaseAuth.instance.currentUser?.uid;

      if (post['userId'] == currentUserId) {
        return false;
      }

      if (widget.postStatus != 'All') {
        final postStatus = post['status']?.toString().trim().toLowerCase();
        if (postStatus != widget.postStatus.trim().toLowerCase()) {
          return false;
        }
      }

      final title = post['title']?.toString().toLowerCase() ?? '';
      final description = post['description']?.toString().toLowerCase() ?? '';
      final category = post['category']?.toString().trim().toLowerCase() ?? '';
      final location = post['location']?.toString().trim().toLowerCase() ?? '';

      final normalizedTitle = normalizeArabic(title);
      final normalizedDescription = normalizeArabic(description);
      final normalizedQuery = normalizeArabic(query);

      if (isSearching) {
        return normalizedTitle.contains(normalizedQuery) ||
            normalizedDescription.contains(normalizedQuery);
      }

      if (isFilteringByLocation) {
        return location.contains(selectedLocationFilter!.trim().toLowerCase());
      }
      selectedLocationFilter = null;

      if (selectedCategoryName != "All") {
        return category == selectedCategoryName.trim().toLowerCase();
      }

      return true;
    }).toList();

    setState(() {
      filteredPosts = results;
    });
  }

  Widget _buildCategoryList() {
    final theme = Theme.of(context);
    return SizedBox(
      height: 55,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(vertical: 5),
        itemCount: Categories.filterCategories.length,
        itemBuilder: (context, index) {
          final isSelected = selectedCategory == index;
          final catName = Categories.filterCategories[index];

          return GestureDetector(
            onTap: () {
              setState(() {
                selectedCategory = index;
                searchController.clear();
                FocusScope.of(context).unfocus();
              });

              applyFilters();
            },
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    offset: const Offset(0, 4),
                    blurRadius: 5,
                    spreadRadius: -2,
                  ),
                ],
                color: isSelected
                    ? ThemeManager.secondary
                    : theme.cardColor,
                border: Border.all(
                  color: isSelected
                      ? ThemeManager.secondary
                      : ThemeManager.softHighlight.withOpacity(0.35),
                  width: 1,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Icon(
                    categoryIcons.icons[catName],
                    size: 18,
                    color: isSelected ? Colors.white : theme.primaryColor,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    "categories.$catName".tr(),
                    style: TextStyle(
                      color: isSelected
                          ? Colors.white
                          : theme.textTheme.titleMedium!.color,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String normalizeArabic(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[أإآٱى]'), 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll(RegExp(r'[ئ]'), 'ي')
        .trim();
  }

  Widget _buildLocationList() {
    final theme = Theme.of(context);
    String displayLocation = "explore_page.campus_facilities".tr();
    if (selectedLocationFilter != null) {
      String translatedLoc = "locations.$selectedLocationFilter".tr();
      displayLocation = translatedLoc.contains("-")
          ? translatedLoc.split("-").last.trim()
          : translatedLoc;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () async {
          searchController.clear();
          final result = await showModalBottomSheet<String>(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (context) => const LocationSelectionSheet(),
          );

          if (result != null) {
            setState(() {
              selectedLocationFilter = result;
            });
            FocusManager.instance.primaryFocus?.unfocus();
            applyFilters();
          }
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.apartment_rounded,
                color: ThemeManager.secondary,
                size: 30,
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      displayLocation,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: theme.textTheme.titleMedium!.color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      selectedLocationFilter == null
                          ? "explore_page.find_items_by_building".tr()
                          : "explore_page.tap_to_change_building".tr(),
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                color: Colors.grey.shade400,
                size: 28,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPosts() {
    if (selectedType == "Location" &&
        selectedLocationFilter == null &&
        searchController.text.isEmpty) {
      return Expanded(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(
                  height: 70,
                  width: 120,
                  child: Icon(
                    Icons.location_on_outlined,
                    size: 60,
                    color: Color.fromARGB(97, 228, 151, 63),
                  ),
                ),
                Text(
                  "explore_page.select_location_continue".tr(),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                ),
                const SizedBox(height: 2),
                SizedBox(
                  width: 200,
                  child: Text(
                    "explore_page.choose_campus_facility".tr(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: Colors.grey[500],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      return Expanded(
        child: filteredPosts.isEmpty
            ? Center(
                child: Text(
                  "explore_page.no_posts".tr(),
                  style: const TextStyle(color: Colors.grey),
                ),
              )
            : RefreshIndicator(
                onRefresh: loadPosts,
                color: ThemeManager.primaryBlue,
                backgroundColor: Colors.white,
                child: GridView.builder(
                  padding: const EdgeInsets.all(10),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 0.65,
                  ),
                  itemCount: filteredPosts.length,
                  itemBuilder: (context, index) {
                    final post = filteredPosts[index];
                    final title = post['title'] ?? "explore_page.no_title".tr();
                    final docId = post['docId'];
                    final status = post['status'] ?? 'Found';
                    final description =
                        post['description'] ??
                        "explore_page.no_description".tr();
                    final createdAt = post['createdAt'];
                    final images = post['images'] as List<dynamic>? ?? [];
                    final postUserId = post['userId'];
                    final String category = post['category'] ?? 'General';

                    return ExplorePostCard(
                      focusNode: _focusNode,
                      post: post,
                      docId: docId,
                      title: title,
                      status: status,
                      createdAt: createdAt,
                      description: description,
                      images: images,
                      userId: postUserId,
                      category: category,
                    );
                  },
                ),
              ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
      },
      child: Scaffold(
        //  backgroundColor: const Color(0xFFD5D5D5),
        resizeToAvoidBottomInset: false,
        body: Column(
          children: [
            const SizedBox(height: 20),
            _buildSearch(),
            const SizedBox(height: 15),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Text(
                    "explore_page.browse_by".tr(),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  SizedBox(width: 8),
                  PopupMenuButton<String>(
                    color: theme.popupMenuTheme.color,

                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    offset: const Offset(0, 30),
                    onOpened: () {
                      setState(() {
                        searchController.clear();
                      });
                    },
                    //  color: Colors.white,
                    onSelected: (String value) {
                      setState(() {
                        selectedType = value;
                        FocusManager.instance.primaryFocus?.unfocus();
                        FocusScope.of(context).unfocus();
                        if (selectedType == "Categories") {
                          selectedLocationFilter = null;
                          selectedCategory = 0;
                          applyFilters();
                        }
                      });
                    },
                    itemBuilder: (BuildContext context) =>
                        <PopupMenuEntry<String>>[
                          PopupMenuItem<String>(
                            value: 'Categories',
                            child: Text(
                              "explore_page.categories_type".tr(),
                              style: TextStyle(
                                color: selectedType == 'Categories'
                                    ? ThemeManager.primaryYellow
                                    : theme.textTheme.titleMedium!.color,
                                fontWeight: selectedType == 'Categories'
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                          ),
                          PopupMenuItem<String>(
                            value: 'Location',
                            child: Text(
                              "explore_page.location_type".tr(),
                              style: TextStyle(
                                color: selectedType == 'Location'
                                    ? ThemeManager.primaryYellow
                                    : theme.textTheme.titleMedium!.color,
                                fontWeight: selectedType == 'Location'
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                          ),
                        ],
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: ThemeManager.primaryYellow,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            selectedType == 'Categories'
                                ? "explore_page.categories_type".tr()
                                : "explore_page.location_type".tr(),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 5),
                          const Icon(
                            Icons.arrow_drop_down,
                            size: 18,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: selectedType.toLowerCase() == 'categories'
                    ? _buildCategoryList()
                    : _buildLocationList(),
              ),
            ),
            const SizedBox(height: 15),
            isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: ThemeManager.primaryBlue,
                    ),
                  )
                : _buildPosts(),
          ],
        ),
      ),
    );
  }
}
