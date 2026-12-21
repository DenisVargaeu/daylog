import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/section_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/models/book_item.dart';
import '../../../../shared/widgets/expressive_loading_screen.dart';
import '../../../../shared/widgets/expressive_section.dart';

/// Opens a Material 3 Expressive bottom sheet to create or edit a tracked book.
Future<({String title, int totalPages})?> showBookEditorSheet(
  BuildContext context, {
  BookItem? existing,
}) {
  return showModalBottomSheet<({String title, int totalPages})>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (ctx) => _BookEditorSheet(existing: existing),
  );
}

class _BookEditorSheet extends StatefulWidget {
  const _BookEditorSheet({this.existing});

  final BookItem? existing;

  @override
  State<_BookEditorSheet> createState() => _BookEditorSheetState();
}

class _BookEditorSheetState extends State<_BookEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _pagesController;

  @override
  void initState() {
    super.initState();
    _titleController =
        TextEditingController(text: widget.existing?.title ?? '');
    _pagesController = TextEditingController(
      text:
          widget.existing != null ? widget.existing!.totalPages.toString() : '',
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _pagesController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final title = _titleController.text.trim();
    final totalPages = int.parse(_pagesController.text.trim());
    Navigator.of(context).pop((title: title, totalPages: totalPages));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final readingTone = SectionColors.reading(theme.brightness);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ExpressiveIconBadge(
                  icon: Icons.menu_book_rounded,
                  backgroundColor: readingTone.container,
                  foregroundColor: readingTone.onContainer,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.existing == null
                        ? l10n.t('reading_add_book')
                        : l10n.t('reading_edit_book'),
                    style: theme.textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _titleController,
              autofocus: widget.existing == null,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              maxLength: DaylogValidators.maxBookTitleLength,
              decoration: InputDecoration(
                labelText: l10n.t('reading_book_title_label'),
                hintText: l10n.t('reading_book_title_hint'),
                prefixIcon: const Icon(Icons.auto_stories_outlined),
              ),
              validator: DaylogValidators.validateBookTitle,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _pagesController,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: l10n.t('reading_total_pages_label'),
                hintText: l10n.t('reading_total_pages_hint'),
                prefixIcon: const Icon(Icons.format_list_numbered_rounded),
              ),
              validator: DaylogValidators.validateBookTotalPages,
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.t('common_cancel')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.check_rounded),
                    label: Text(l10n.t('common_save')),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens a Material 3 Expressive sheet to log which page the user reached today.
Future<int?> showBookPageLogSheet(
  BuildContext context, {
  required BookItem book,
  required int initialPage,
}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (ctx) => _BookPageLogSheet(
      book: book,
      initialPage: initialPage,
    ),
  );
}

class _BookPageLogSheet extends StatefulWidget {
  const _BookPageLogSheet({
    required this.book,
    required this.initialPage,
  });

  final BookItem book;
  final int initialPage;

  @override
  State<_BookPageLogSheet> createState() => _BookPageLogSheetState();
}

class _BookPageLogSheetState extends State<_BookPageLogSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _pageController;
  late int _previewPage;

  @override
  void initState() {
    super.initState();
    _previewPage = widget.initialPage.clamp(0, widget.book.totalPages);
    _pageController = TextEditingController(
      text: _previewPage > 0 ? _previewPage.toString() : '',
    );
    _pageController.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    final parsed = int.tryParse(_pageController.text.trim());
    if (parsed != null) {
      final clamped = parsed.clamp(0, widget.book.totalPages);
      if (clamped != _previewPage) {
        setState(() => _previewPage = clamped);
      }
    }
  }

  void _bump(int delta) {
    HapticFeedback.selectionClick();
    final next = (_previewPage + delta).clamp(0, widget.book.totalPages);
    _pageController.text = next.toString();
    _pageController.selection = TextSelection.collapsed(
      offset: _pageController.text.length,
    );
    setState(() => _previewPage = next);
  }

  void _setExact(int page) {
    HapticFeedback.selectionClick();
    final clamped = page.clamp(0, widget.book.totalPages);
    _pageController.text = clamped.toString();
    _pageController.selection = TextSelection.collapsed(
      offset: _pageController.text.length,
    );
    setState(() => _previewPage = clamped);
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final parsed = int.parse(_pageController.text.trim());
    Navigator.of(context).pop(parsed.clamp(0, widget.book.totalPages));
  }

  @override
  void dispose() {
    _pageController.removeListener(_onTextChanged);
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final readingTone = SectionColors.reading(theme.brightness);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final progress = widget.book.totalPages <= 0
        ? 0.0
        : (_previewPage / widget.book.totalPages).clamp(0.0, 1.0);
    final pct = (progress * 100).round();

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ExpressiveIconBadge(
                  icon: Icons.bookmark_added_rounded,
                  backgroundColor: readingTone.container,
                  foregroundColor: readingTone.onContainer,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.book.title,
                        style: theme.textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        l10n.tf('reading_page_of_total', {
                          'page': _previewPage,
                          'total': widget.book.totalPages,
                        }),
                        style: AppTypography.tabular(
                          theme.textTheme.bodySmall?.copyWith(
                            color: readingTone.accent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: readingTone.container,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$pct%',
                    style: AppTypography.tabular(
                      theme.textTheme.labelLarge?.copyWith(
                        color: readingTone.onContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ExpressiveWavyProgress(
              value: progress,
              height: 12,
              activeColor: readingTone.accent,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _pageController,
              autofocus: true,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: l10n.t('reading_current_page_label'),
                suffixText: '/ ${widget.book.totalPages}',
                prefixIcon: const Icon(Icons.menu_book_rounded),
              ),
              validator: (v) => DaylogValidators.validateBookPageNumber(
                v,
                widget.book.totalPages,
              ),
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final delta in const [5, 10, 20, 50])
                  ActionChip(
                    label: Text('+$delta'),
                    onPressed: () => _bump(delta),
                  ),
                ActionChip(
                  avatar: Icon(
                    Icons.done_all_rounded,
                    size: 16,
                    color: readingTone.onContainer,
                  ),
                  backgroundColor: readingTone.container,
                  labelStyle: theme.textTheme.labelMedium?.copyWith(
                    color: readingTone.onContainer,
                    fontWeight: FontWeight.w600,
                  ),
                  label: Text(l10n.t('reading_finished')),
                  onPressed: () => _setExact(widget.book.totalPages),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.t('common_cancel')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: readingTone.accent,
                      foregroundColor: theme.brightness == Brightness.dark
                          ? scheme.surface
                          : Colors.white,
                    ),
                    onPressed: _submit,
                    icon: const Icon(Icons.check_rounded),
                    label: Text(l10n.t('common_save')),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Book reading tracker section inside the Daily Journal editor.
class ReadingJournalSection extends StatefulWidget {
  const ReadingJournalSection({
    super.key,
    required this.books,
    required this.todayLogs,
    required this.latestPageByBook,
    required this.onAddBook,
    required this.onEditBook,
    required this.onArchiveBook,
    required this.onDeleteBook,
    required this.onLogPage,
    required this.onClearTodayLog,
  });

  final List<BookItem> books;
  final List<BookReadingLogItem> todayLogs;
  final Map<int, int> latestPageByBook;
  final VoidCallback onAddBook;
  final ValueChanged<BookItem> onEditBook;
  final ValueChanged<BookItem> onArchiveBook;
  final ValueChanged<BookItem> onDeleteBook;
  final void Function(BookItem book, int pageNumber) onLogPage;
  final ValueChanged<int> onClearTodayLog;

  @override
  State<ReadingJournalSection> createState() => _ReadingJournalSectionState();
}

class _ReadingJournalSectionState extends State<ReadingJournalSection> {
  static const int _collapsedBookLimit = 3;
  bool _booksExpanded = false;

  Widget _buildBookCard(
    BuildContext context,
    BookItem book,
    Map<int, BookReadingLogItem> todayLogByBook,
    CategoryTone readingTone,
  ) {
    return _BookProgressCard(
      book: book,
      todayLog: todayLogByBook[book.id],
      lastKnownPage: widget.latestPageByBook[book.id],
      tone: readingTone,
      onEdit: () => widget.onEditBook(book),
      onArchive: () => widget.onArchiveBook(book),
      onDelete: () => widget.onDeleteBook(book),
      onTapLogPage: () async {
        final seedPage = todayLogByBook[book.id]?.pageNumber ??
            widget.latestPageByBook[book.id] ??
            0;
        final page = await showBookPageLogSheet(
          context,
          book: book,
          initialPage: seedPage,
        );
        if (page != null) {
          widget.onLogPage(book, page);
        }
      },
      onQuickBump: (delta) {
        HapticFeedback.selectionClick();
        final base = todayLogByBook[book.id]?.pageNumber ??
            widget.latestPageByBook[book.id] ??
            0;
        final next = (base + delta).clamp(0, book.totalPages);
        widget.onLogPage(book, next);
      },
      onClearToday: todayLogByBook.containsKey(book.id)
          ? () => widget.onClearTodayLog(book.id)
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final readingTone = SectionColors.reading(theme.brightness);

    final todayLogByBook = {for (final l in widget.todayLogs) l.bookId: l};

    // Show today's logged books and active unfinished books first so the
    // top 3 visible cards are always the most relevant ones.
    final orderedBooks = List<BookItem>.from(widget.books)
      ..sort((a, b) {
        final aToday = todayLogByBook.containsKey(a.id);
        final bToday = todayLogByBook.containsKey(b.id);
        if (aToday != bToday) return aToday ? -1 : 1;

        final aPage = todayLogByBook[a.id]?.pageNumber ??
            widget.latestPageByBook[a.id] ??
            0;
        final bPage = todayLogByBook[b.id]?.pageNumber ??
            widget.latestPageByBook[b.id] ??
            0;
        final aDone = a.totalPages > 0 && aPage >= a.totalPages;
        final bDone = b.totalPages > 0 && bPage >= b.totalPages;
        if (aDone != bDone) return aDone ? 1 : -1;
        return 0;
      });

    final visibleBooks = orderedBooks.take(_collapsedBookLimit).toList();
    final hiddenBooks = orderedBooks.length > _collapsedBookLimit
        ? orderedBooks.sublist(_collapsedBookLimit)
        : const <BookItem>[];

    final subtitle = widget.todayLogs.isNotEmpty
        ? widget.todayLogs
            .map(
              (l) => '${l.bookTitle}: ${l.progressPercent}%',
            )
            .join(' · ')
        : widget.books.isEmpty
            ? l10n.t('reading_subtitle_empty')
            : l10n.booksCount(widget.books.length);

    return ExpressiveSurface(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExpressiveIconBadge(
                icon: Icons.menu_book_rounded,
                backgroundColor: readingTone.container,
                foregroundColor: readingTone.onContainer,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.t('reading_title'),
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  backgroundColor: readingTone.container,
                  foregroundColor: readingTone.onContainer,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                onPressed: widget.onAddBook,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(l10n.t('reading_add_book')),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (widget.books.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: readingTone.container.withValues(alpha: 0.42),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.t('reading_empty_title'),
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: readingTone.onContainer,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.t('reading_empty_body'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      backgroundColor: readingTone.container,
                      foregroundColor: readingTone.onContainer,
                    ),
                    onPressed: widget.onAddBook,
                    icon: const Icon(Icons.auto_stories_rounded, size: 18),
                    label: Text(l10n.t('reading_add_first_book')),
                  ),
                ],
              ),
            )
          else
            Column(
              children: [
                for (var i = 0; i < visibleBooks.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _buildBookCard(
                    context,
                    visibleBooks[i],
                    todayLogByBook,
                    readingTone,
                  ),
                ],
                if (hiddenBooks.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Material(
                    color: readingTone.container.withValues(alpha: 0.42),
                    borderRadius: BorderRadius.circular(14),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () =>
                          setState(() => _booksExpanded = !_booksExpanded),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.auto_stories_outlined,
                              size: 18,
                              color: readingTone.onContainer,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _booksExpanded
                                    ? l10n.t('reading_show_less_books')
                                    : l10n.tf('reading_show_more_books', {
                                        'n': hiddenBooks.length,
                                      }),
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: readingTone.onContainer,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            AnimatedRotation(
                              turns: _booksExpanded ? 0.5 : 0.0,
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              child: Icon(
                                Icons.expand_more_rounded,
                                color: readingTone.onContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: _booksExpanded
                        ? Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Column(
                              children: [
                                for (var i = 0;
                                    i < hiddenBooks.length;
                                    i++) ...[
                                  if (i > 0) const SizedBox(height: 10),
                                  _buildBookCard(
                                    context,
                                    hiddenBooks[i],
                                    todayLogByBook,
                                    readingTone,
                                  ),
                                ],
                              ],
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _BookProgressCard extends StatelessWidget {
  const _BookProgressCard({
    required this.book,
    required this.todayLog,
    required this.lastKnownPage,
    required this.tone,
    required this.onEdit,
    required this.onArchive,
    required this.onDelete,
    required this.onTapLogPage,
    required this.onQuickBump,
    this.onClearToday,
  });

  final BookItem book;
  final BookReadingLogItem? todayLog;
  final int? lastKnownPage;
  final CategoryTone tone;
  final VoidCallback onEdit;
  final VoidCallback onArchive;
  final VoidCallback onDelete;
  final VoidCallback onTapLogPage;
  final ValueChanged<int> onQuickBump;
  final VoidCallback? onClearToday;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;

    final effectivePage = todayLog?.pageNumber ?? lastKnownPage ?? 0;
    final fraction = book.totalPages <= 0
        ? 0.0
        : (effectivePage / book.totalPages).clamp(0.0, 1.0);
    final percent = (fraction * 100).round();
    final isFinished = book.totalPages > 0 && effectivePage >= book.totalPages;
    final loggedToday = todayLog != null;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: loggedToday
            ? tone.container.withValues(alpha: 0.42)
            : scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  book.title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: isFinished
                      ? SectionColors.activity(theme.brightness).container
                      : tone.container,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  isFinished ? l10n.t('reading_finished') : '$percent%',
                  style: AppTypography.tabular(
                    theme.textTheme.labelSmall?.copyWith(
                      color: isFinished
                          ? SectionColors.activity(theme.brightness).onContainer
                          : tone.onContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                iconSize: 20,
                onSelected: (action) {
                  if (action == 'edit') onEdit();
                  if (action == 'archive') onArchive();
                  if (action == 'delete') onDelete();
                },
                itemBuilder: (ctx) => [
                  PopupMenuItem(
                    value: 'edit',
                    child: Text(l10n.t('reading_edit_book')),
                  ),
                  PopupMenuItem(
                    value: 'archive',
                    child: Text(l10n.t('reading_archive_book')),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      l10n.t('reading_delete_book'),
                      style: TextStyle(color: scheme.error),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          ExpressiveWavyProgress(
            value: fraction,
            height: 10,
            activeColor: isFinished
                ? SectionColors.activity(theme.brightness).accent
                : tone.accent,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  loggedToday
                      ? l10n.tf('reading_page_of_total', {
                          'page': todayLog!.pageNumber,
                          'total': book.totalPages,
                        })
                      : lastKnownPage != null
                          ? '${l10n.tf('reading_last_logged', {
                                  'page': lastKnownPage!
                                })} · / ${book.totalPages}'
                          : '${l10n.t('reading_not_started')} · ${book.totalPages}',
                  style: AppTypography.tabular(
                    theme.textTheme.labelMedium?.copyWith(
                      color: loggedToday
                          ? tone.onContainer
                          : scheme.onSurfaceVariant,
                      fontWeight:
                          loggedToday ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              ),
              if (onClearToday != null)
                IconButton(
                  onPressed: onClearToday,
                  tooltip: l10n.t('reading_clear_today_log'),
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  backgroundColor: tone.container,
                  foregroundColor: tone.onContainer,
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: onTapLogPage,
                icon: Icon(
                  loggedToday ? Icons.edit_rounded : Icons.bookmark_add_rounded,
                  size: 16,
                ),
                label: Text(
                  loggedToday
                      ? l10n.t('reading_update_page')
                      : l10n.t('reading_log_page'),
                ),
              ),
              if (!isFinished) ...[
                ActionChip(
                  visualDensity: VisualDensity.compact,
                  label: const Text('+10'),
                  onPressed: () => onQuickBump(10),
                ),
                ActionChip(
                  visualDensity: VisualDensity.compact,
                  label: const Text('+25'),
                  onPressed: () => onQuickBump(25),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
