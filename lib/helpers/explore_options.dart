import 'package:flutter/material.dart';

class Categories {
  static const List<String> categories = [
    "Electronics",
    "IDs & Cards",
    "Books & Documents",
    "Cash",
    "Bags",
    "Accessories",
    "Keys & Wallets",
    "Clothing",
    "Others",
  ];

  static const List<String> filterCategories = [
    "All",
    "Electronics",
    "IDs & Cards",
    "Books & Documents",
    "Cash",
    "Bags",
    "Accessories",
    "Keys & Wallets",
    "Clothing",
    "Others",
  ];
}

class categoryIcons {
  static const Map<String, IconData> icons = {
    "All": Icons.grid_view_rounded,
    "Electronics": Icons.devices,
    "IDs & Cards": Icons.badge,
    "Books & Documents": Icons.menu_book_outlined,
    "Cash": Icons.money_rounded,
    "Bags": Icons.work,
    "Accessories": Icons.diamond_outlined,
    "Keys & Wallets": Icons.wallet,
    "Clothing": Icons.checkroom_rounded,
    "Others": Icons.category,
  };
}

class LocationData {
  static const List<String> locations = [
    "Building 1",
    "Building 2",
    "Building 3",
    "Building 4",
    "Building 5",
    "Building 6",
    "Building 7",
    "Building 8",
    "Building 9",
  ];
}
