import 'package:flutter/material.dart';

import '../../../../../../../core/extensions/context_extensions.dart';
import '../../../../../../../core/theme/app_colors.dart';
import '../../models/auth_countries.dart';
import 'auth_flag.dart';

Future<AuthCountry?> showAuthCountryPicker(
  BuildContext context,
  AuthCountry selected,
  List<AuthCountry> countries,
) {
  return showModalBottomSheet<AuthCountry>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) =>
        AuthCountryPickerSheet(selected: selected, countries: countries),
  );
}

class AuthCountryPickerSheet extends StatefulWidget {
  const AuthCountryPickerSheet({
    required this.selected,
    required this.countries,
    super.key,
  });

  final AuthCountry selected;
  final List<AuthCountry> countries;

  @override
  State<AuthCountryPickerSheet> createState() => _AuthCountryPickerSheetState();
}

class _AuthCountryPickerSheetState extends State<AuthCountryPickerSheet> {
  static const _pageSize = 20;

  final _search = TextEditingController();
  var _query = '';
  var _shown = _pageSize;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final query = _query.trim().toLowerCase();
    final source = widget.countries.isEmpty
        ? AuthCountries.all
        : widget.countries;
    final items = source.where((country) {
      if (query.isEmpty) return true;
      return country.name.toLowerCase().contains(query) ||
          country.dialCode.contains(query) ||
          country.iso.toLowerCase().contains(query);
    }).toList();

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.72,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE4E7EC),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: TextField(
                controller: _search,
                autofocus: true,
                cursorColor: AppColors.gradientViolet,
                onChanged: (value) => setState(() {
                  _query = value;
                  _shown = _pageSize;
                }),
                decoration: InputDecoration(
                  hintText: l10n.authSearchCountry,
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: const Color(0xFFF6F7FB),
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Text(
                        l10n.authNoCountry,
                        style: const TextStyle(color: AppColors.inkMuted),
                      ),
                    )
                  : ListView.builder(
                      itemCount: items.length <= _shown
                          ? items.length
                          : _shown + 1,
                      itemBuilder: (context, index) {
                        if (index == _shown) {
                          return TextButton(
                            onPressed: () => setState(
                              () => _shown += _pageSize,
                            ),
                            child: Text(l10n.commonLoadMore),
                          );
                        }
                        final country = items[index];
                        final selected =
                            country.iso == widget.selected.iso &&
                            country.dialCode == widget.selected.dialCode;
                        return ListTile(
                          onTap: () => Navigator.of(context).pop(country),
                          selected: selected,
                          selectedTileColor: const Color(0xFFF4F0FF),
                          leading: AuthFlag(country: country),
                          title: Text(
                            country.name,
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                country.dialCode,
                                style: const TextStyle(
                                  color: AppColors.inkMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (selected) ...[
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.check_rounded,
                                  color: AppColors.gradientViolet,
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
