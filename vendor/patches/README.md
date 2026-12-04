# Patches applied to vendored gitg code

Each file under `src/vendor-gitg/` is byte for byte the file of gitg 44, or it has a patch here. Each patch has a section below that gives the cause and the cost. Thus a move to a later gitg is a mechanical task. `tests/vendor/check-closure.sh` makes sure that each patch turns the upstream file into the vendored file, and that each patch has its section.

To make a patch again, first run `vendor/fetch-upstream.sh`, then:

    cd src/vendor-gitg
    diff -u --label a/<path> --label b/<path> ../../vendor/upstream/<path> <path>

A patch for a Vala file has the name of the file without `.vala`. A patch for another file has the whole file name, for example `resources.xml.patch`.

Twenty files have patches. Five of them remove the line selection from the diff pane, and the five have the same cause. The cause is given once, under `gitg-diff-view-file-renderer-text.patch`, and the other four refer to it.

gitrl-f takes these patches from gitrl-z, which vendors the same source. The differences are these:

- gitrl-f does not take gitrl-z's patch to `gitg-lanes.vala`, which changes the settings schema that the lanes read. gitrl-f has a history, and it reads gitg's own `preferences.history` settings. Its own patch to that file is a different one, below.
- From gitrl-z's patch to `gitg-color.vala`, gitrl-f takes `Color.from_index()`. Its palette has fewer colours than the palette of gitrl-z.
- The diff pane keeps gitg's Unif and Split switcher on each file, which gitrl-z hides.
- The parts of four patches that give the find bar of the diff its view of the pane, and all of `gitg-diff-view-file-info.patch`, are gitrl-f's own. gitrl-z has no find in the diff.
- The part of `gitg-diff-view.patch` that gives the commit message to the search of the list, and all of `gitg-diff-view-commit-details.patch`, are gitrl-f's own.
- The part of `gitg-diff-view.patch` that shows the total of the lines, the call of `add_lines()` in `gitg-diff-view-file.patch`, and all of `gitg-diff-view.ui.patch` and `gitg-diff-stat.patch`, are gitrl-f's own.
- The patches add no comments to gitg's code. The reasons are here.

## gitg-repository.patch

Removes `Gitg.Repository.stage`, its field, `init_repository()`, and the three wrappers `create_branch()`, `create_reference()` and `create_symbolic_reference()`.

**Why.** `stage` makes a `Gitg.Stage` on demand. That class is the staging area of gitg and its main write path. `init_repository()` makes a new repository on disk. The three wrappers make refs. Nothing in the closure calls them, but while they stay, the binary links `ggit_repository_create_branch`, `ggit_repository_create_reference` and `ggit_repository_create_symbolic_reference`. This was measured on the object files on 2026-09-25. gitrl-z's patch to this file removes `stage` and `init_repository()` only. gitrl-f writes nothing to a repository. No write path is compiled in, because a write path that nothing calls is still a write path. This removal also keeps `gitg-stage.vala`, `gitg-hook.vala` and their gpgme dependency out of the closure.

**Cost.** None. gitrl-f does not stage, does not make repositories and does not make refs.

## gitg-init.patch

Two changes.

**1. Removes the registration of the `Ggit.Remote` -> `Gitg.Remote` factory.** Remote operations are out of scope, so `gitg-remote.vala` is not vendored, and the registration cannot compile.

**2. Removes the CSS provider.** Upstream gives `Gdk.Screen.get_default()` directly to `Gtk.StyleContext.add_provider_for_screen()`. With no display, that value is null, GTK fails a critical assertion, and `Gitg.init()` stops the process. `Gitg.init()` also registers the Ggit type factory that all other code needs. `gitrlf -h`, a ref that matches nothing, and arguments outside a repository must all work with no display, and so must the unit tests. A check for a screen inside `Gitg.init()` is not sufficient: gitrl-f opens the repository to read its refs before GTK opens the display, and `Gitg.init()` does its work on the first call only. Thus a window started in a repository did not get the stylesheet. `Gitrlf.Application.startup()` adds `libgitg-style.css` at the priority that upstream uses, when the screen exists.

**Cost.** The stylesheet is added in a different function. Its content, its priority and its screen are the same as upstream.

## gitg-ext-application.patch

Removes the abstract `remote_lookup` property from the `GitgExt.Application` interface.

**Why.** Its type is `GitgExt.RemoteLookup`, from `gitg-ext-remote-lookup.vala`, which is not vendored for the same cause as above. If the property stayed, each implementation would return a type that does not exist.

**Cost.** None.

## gitg-repository-list-box.patch

Removes the DOAP reading from the rows of the repository chooser.

**Why.** gitg looks for a `.doap` file in the tree of HEAD. It shows the short description and the language tags of that file on the row. This needs `Ide.Doap` from `contrib/ide/` of gitg, about 990 lines of C. `contrib/ide/` needs `contrib/xml-reader/`, which links libxml2. The total is about 1500 lines of vendored C and one more library, for decoration on the rows of repositories that hold a `.doap` file. In practice, almost only GNOME projects have one. gitrl-f depends on no library that gitg does not, and on fewer where it can.

**Cost.** In the repository chooser, a repository that holds a `.doap` file shows no description line and no language tags, where gitg shows them. The branch name and the rest of the row do not change. An ordinary repository has no `.doap` file, and gitg shows nothing more for it either.

The field `d_languages_box` stays bound to the template, but it is not filled, and the compiler gives a note for it. It stays because it is a `[GtkChild]` of `ui/gitg-repository-list-box-row.ui`. Its removal needs a patch to that file too, for no gain.

This patch only removes lines. gitrl-z's patch to this file also indents the lines that stay by one more tab.

## gitg-diff-view-file-renderer-text.patch

Four changes: the selection comes out, the word marks go in, the view records where the text of each line starts, and the colours of a file load in a repository with no working tree.

**1. Removes the line selection** from the diff renderer of gitg. It removes the `DiffSelectable` interface from the class declaration, and the fields `d_selectable`, `d_lines`, `d_has_selection` and `d_doffset`. It also removes the `has_selection` property, `clear_selection()`, the `selection` property, and the `PatchSet.Patch` that the hunk loop made for each added and removed line.

**Why.** `PatchSet` is declared in `gitg-stage.vala`. That file is the staging area of gitg and its main write path. `gitg-repository.patch` removes the property that reaches it, so that it stays out of the closure with `gitg-hook.vala` and gpgme. A selection is only useful if something can stage it, and nothing in gitrl-f can.

Two things stay. `can_select` stays a construct property of the renderer, and `handle_selection` stays one of `Gitg.DiffView`. The two are constructor parameters, and their removal would spread the patch to each call. The two are false in gitrl-f, as they are in the history of gitg.

The `added` and `removed` counters, the regions and the source marks stay, because they have no relation to the selection. The line tints come from the source marks. The stat badge of a file does not read the counters now, because `gitg-diff-view-file.patch` counts the lines in the file itself.

**Cost.** No selection of lines or hunks in the pane. The history of gitg does not offer it either, because it makes `Gitg.DiffView` with `handle_selection` false. Only the Commit activity of gitg shows it, and that activity is out of scope.

**2. Marks the words that changed inside a changed line.** gitg tints the whole line and leaves the reader to find the word.

The addition has four parts:

- `Gitg.WordMarksFunc`, a delegate. Two lines go in, and the words that differ come out, as byte offsets into each line, in pairs of start and end. It returns false when the pair takes no marks, and then neither array is read. The marker is in the application, which this library cannot name, so it arrives as a function.
- `Gitg.WordMarks`, a holder with one static field for that delegate. The application fills it. It is a class of its own because the renderer is internal to this library, and the application must reach the field from outside. The delegate takes no type of the application, so the dependency goes in one direction only. When the field is null, the renderer does what the renderer of gitg does: tints and no marks.
- Two buffer tags, `word-added` and `word-removed`. They are set with the line tints, in a stronger shade of the same colour, and they follow the theme in the same way. Each tag is a background and not an underline, so that a mark is seen at a glance. The syntax colours are foregrounds, and they stay easy to read through it.
- A pairing pass in `add_hunk`. The first removed line of a change pairs with the first added line, and the second with the second. The run ends at the next context line. A line with no partner, and a pair that the marker declines, keep their tint and take no marks. Each renderer reads each line of the hunk, whatever its style. Thus a half of the split view finds the pairs from the two sides, and marks only the lines that it shows. It holds the lines that it does not show with no buffer line.

A line of the kind "\ No newline at end of file" does not end the run. gitg reads it as a context line, and without this, a removed line and an added line at the end of a file, where each has no newline, do not pair. gitrl-z's patch ends the run there, and gitrl-f does not.

A marked line takes its buffer line from the place where its text goes in. It does not use the count of lines that the hunk loop keeps. In the unified view, a line with no newline and the marker after it share one buffer line, but the count adds two. Thus the added line after the marker took its marks on the next buffer line, which does not hold the added text. The split view did not show the fault, because each half shows only one of the two lines.

The offsets are byte offsets because they index a string, but a text buffer counts characters. The two are different on the first line that holds a character outside ASCII. Thus each offset becomes a character offset before a tag is applied.

**3. Records where the text of each line starts.** For each line of each hunk, in the order of the hunks, the view keeps the character offset in its buffer where the text of that line goes in. `get_line_offset()` gives it, or -1 for a line that the view does not show. The halves of the split view do not show the lines of the other side. No view shows the "\ No newline at end of file" lines as lines of their own.

**Why.** The find bar of the diff marks a text in the lines of a file, and it must put each mark at the correct place in the buffer. A search of the buffer text does not give the same result. The marker line goes into the buffer on the same line as the line before it. The unified view of a file whose last line changes and has no newline shows `old end\ No newline at end of file` on one buffer line (measured in the UI test, 2026-10-01). A search of the buffer then finds text in the marker, and text across the join, that is in no line of the diff. The split view adds empty lines where one side has more lines than the other. With the offsets, a mark goes on the text of its line and nowhere else.

**Cost.** One integer for each line of each hunk.

**4. Lets the colours of a file load when the file has no place on disk.** The content type is guessed with no file name when the location of the file is null, and `init_highlighting_buffer_from_stream()` takes a null location, as its body already allows.

**Why.** In a repository with no working tree, a file has no location. gitg asked the null location for its name, and GIO gave the critical message "g_file_get_basename: assertion 'G_IS_FILE (file)' failed" each time such a repository showed a diff (seen in the UI test of the menu of a file, 2026-10-01).

**Cost.** None. A file with a location loads as before.

## gitg-diff-view-file-renderer-text-split.patch

Three changes.

**1. The same removal in the split renderer:** the `DiffSelectable` interface, the `has_selection` property, `clear_selection()` and the `selection` property. Upstream had already put the bodies of the three in comments. The split view gave no selection and returned an empty `PatchSet`. So what goes is three members that only named a type from `gitg-stage.vala`. `can_select` stays, for the cause given above.

**2. The two sides scroll left and right together.** When the horizontal adjustment of one side changes, `follow()` gives its value to the other. A flag stops the change that comes back, so a side that is wider than the other can scroll to its end.

**Why.** In gitg, each side of the split view has its own horizontal scroll bar, and a line then shows at two different places. The operator asked that the two move together.

**Cost.** Two handlers and a flag. The vertical scroll is not changed: the two sides are in one scrolled pane for that already.

**3. Gives its two text views, left then right, through `get_text_views()`.** `gitg-diff-view-file.patch` gives them to gitrl-f. The cause is given there.

## gitg-diff-view-file-renderer-textable.patch

Removes `DiffSelectable` from the base list of the interface, one line.

**Why.** The two renderers above implement this interface, and neither implements `DiffSelectable` now.

## gitg-diff-view-file.patch

Four changes: the selection comes out, the text views of a file are made only when they show, gitrl-f can read the lines and the views of a file, and gitrl-f can add items to the menu of a file.

**1. Removes `has_selection()`, `clear_selection()` and `get_selection()`**, which asked each renderer of one file for its selection.

**Why.** Their return type or their cast names `DiffSelectable` or `PatchSet`. Nothing calls them after `gitg-diff-view.patch`.

gitrl-z's patch to this file also hides the Unif and Split switcher of each file. gitrl-f keeps the switcher as gitg has it.

**2. Makes the text views of a file only when they show.** When a commit is selected, gitg makes three text views for each of its files. These are the unified view and the two halves of the split view. Each view loads the old file and the new file and colours them. A commit with more than one file starts with its files folded, so most of this work does not show.

Now the file keeps its hunks. It makes the unified view when the file opens, and the split view when Split is chosen, and then gives the hunks to that view. The file makes its Unif and Split pages, and with them the buttons of the switcher, when it first opens. After that, the switcher is as gitg has it. The file counts the added and removed lines for its header from the hunks, because no view counts them before the file opens. It gives the lines of each hunk to `add_lines()` of its badge, from `gitg-diff-stat.patch`. For each view that it makes, the file sends `renderer_added`, and `gitg-diff-view.patch` binds the view there.

**Why.** Before this change, a click on a commit with more than one file made the diff in 75 to 254 ms. The highlighting then kept the pane busy for up to 1.3 s after the click. After this change, the diff took 16 to 57 ms, with no busy time after it. This was measured under Xvfb on a copy of this repository at 0.3.0, in runs of twelve clicks, on 2026-09-27. The pages cost time too. On a commit that adds 118 files, the diff showed after 627 to 704 ms when each file made its pages at once. It showed after 536 to 575 ms when the pages wait for the first open.

**Cost.** A view is made when its file first opens, or when Split is first chosen. A commit with one file opens at once, and its diff took 20 to 81 ms.

**3. Makes the class public, with five members for the find bar of the diff.**

- `get_lines()` gives the lines of all the hunks of the file, in order, when the file shows its diff as text. It gives no lines for a binary file, and for a file that shows another page, such as an image.
- `split` is true when the Split page shows.
- `get_text_views()` gives the text views of the page that shows: one for Unif, two for Split, left then right. It gives none before the page is made.
- `get_line_offset()` gives where the text of a line starts in one of those views, from `gitg-diff-view-file-renderer-text.patch`.
- `page_shown` is sent when the file shows another page. The first open of a file is one of these, because it adds the Unif page. The view of a page is made before the signal is sent.

`expanded` was already a property. gitrl-f sets it to open a folded file.

`renderer_list`, `renderer_added` and `add_renderer()` become internal. Their types are internal to this library, and a public class cannot have public members of such a type. `info` stays public, because a construct property must be public. Thus `gitg-diff-view-file-info.patch` makes its class public.

**Why.** The find bar of the diff searches every file of the commit, folded files included. It must know the lines of a file before its views are made, open a folded file, and mark the views when they are made. gitg keeps the lines of a file in a private field and has no public type for a file. A search of the widget tree gives the views, but not the lines of a folded file, or the buffer place of a line.

**Cost.** The class is public, so it is in the interface file of the library. The five members only read state or send a signal. `expanded` changes nothing that a click on the arrow does not.

**4. Lets gitrl-f add items to the menu of a file, and opens the menu in a repository with no working tree.** gitg makes the menu of a file when the second mouse button presses its header. The menu has Open file, Open containing folder and Copy file path, and gitg connects it only when the repository has a working tree. Now the menu is connected in every repository. Before the menu opens, the new signal `populate_menu` gives the menu and the path of the file from the top of the repository, and a handler can add items to it. gitg's three items need a file on disk, so they show only with a working tree. A menu that has no item does not open.

**Why.** gitrl-f adds Show history of this file to that menu. JetBrains IDEs, GitLens and GitKraken put the history of a file in the menu of the file, so a user looks for it there. The history of a file needs no file on disk, so the menu must open in a bare repository too.

**Cost.** One signal and one small method. In a repository with a working tree, gitg's items are the same, in the same order.

## gitg-diff-view-file-info.patch

Two changes of one word each.

**1. Makes the class `Gitg.DiffViewFileInfo` public.**

**Why.** `gitg-diff-view-file.patch` makes `Gitg.DiffViewFile` public, and its `info` is a construct property. The compiler refuses an internal construct property: "construct properties must be public". A public property cannot have an internal type, so the type of `info` becomes public too. Its members name only public types.

**Cost.** None. gitrl-f does not use the class.

**2. Lets the guess of the content type take no file name.** The parameter `basename` of `guess_content_type()` can be null.

**Why.** In a repository with no working tree, a file has no place on disk, so its name on disk is null. The parameter could not be null, so the code that the compiler makes stopped the guess with the critical message "assertion 'basename != NULL' failed" each time such a repository showed a diff (seen in the UI test of the menu of a file, 2026-10-01). `GLib.ContentType.guess()` takes a null file name and guesses from the data.

**Cost.** None.

## gitg-diff-view-file.ui.patch

Removes the slide from the fold of each file. The revealer that holds the diff of a file has no transition.

**Why.** gitg gives the last file of a commit all the free height of the pane, so that its diff fills the pane. The revealer gets that height too, and the slide only changes the height that the revealer asks for. Thus the slide does not show. When a file opens, its text shows at once. When a file closes, its text stays at full height for the 250 ms of the slide, and then goes. The operator saw this as a slow close. After a click on the arrow, the text went after 250 to 270 ms, and came back after 0.1 ms (measured under Xvfb, 2026-09-26). With no transition, the text goes on the click.

**Cost.** No file of the pane slides open or shut.

## gitg-diff-view.patch

Eight changes: the selection comes out, a text view is bound when its file makes it, the rows of the files are added in batches, gitrl-f can read the rows, gitrl-f can read the parent that the diff compares with, the message wraps, gitrl-f can mark the message, and the pane shows the total of the lines.

**1. Removes the `has_selection` property**, `on_selection_changed()` and the two calls to it, `get_selection()` and `clear_selection()`.

**Why.** The same cause as the renderer. `get_selection()` returns `PatchSet[]`, and the rest keep that property in step with the renderers.

`handle_selection` stays, as given above, and is false. gitrl-z's patch to this file also adds a property that sets the view of every file at once. gitrl-f keeps the switcher of each file and does not take that property.

**Cost.** None. Selection only feeds staging, which gitrl-f does not have.

**2. Binds a text view when the file makes it.** The bindings of `highlight`, `wrap-lines` and `tab-width`, and the value of `maxlines`, move from the delta callback to `bind_renderer()`. The file calls it through `renderer_added`, because the file now makes its views later, as `gitg-diff-view-file.patch` gives. The plan of the file, from part 3, keeps the value of `maxlines` that gitg gives at that point. Thus each view gets the same value as in gitg.

**Cost.** None. A view gets the same settings, at a later time.

**3. Adds the rows of the files in batches.** The loop over the diff does not make a row for each file now. It keeps a `DiffViewFilePlan` for each file: the file info, the kinds of view, the value of `maxlines` and the hunks. `add_files()` makes the rows of the first 20 plans at once. It makes the next 20 in an idle call at low priority, and it continues until all the rows show. If the diff changes before all the rows are made, the cancellable of the old diff stops the rest.

**Why.** Each row takes time to make, to add to the pane and to lay out. On a commit that adds 118 files, the diff showed after 536 to 575 ms, with all the rows at once. With batches, the first 20 rows showed after 102 to 149 ms, and all 118 rows were in the pane after 356 to 407 ms. A commit with 20 files or fewer shows as before. This was measured under Xvfb on a copy of this repository, on 2026-09-27.

**Cost.** On a big commit, the rows after the first 20 come in after the first paint. The scroll bar grows while they come in.

**4. Gives the rows of the files, and a signal when they change.** `get_files()` gives the row of each file, in the order of the pane. `files_changed` is sent after each batch of rows from part 3. The first batch of a new diff comes after the rows of the old diff are removed. Thus the signal also tells that the rows were replaced.

**Why.** The find bar of the diff searches the files of the commit that shows, and it must search again when more files come in. The grid that holds the rows is private. A `Gtk.Grid` gives its children in the reverse of the order in which they were added. For a commit of `a.txt` to `d.bin`, it gave `d.bin` first (measured in the UI test, 2026-10-01). Thus the view keeps its own list of the rows, in the order in which `add_files()` adds them, which is the order of the pane. It empties the list when it removes the old rows, and `get_files()` gives a copy of the list. Two earlier versions asked the grid. The first asked for the child at each row. On a commit of 1000 files with the find bar open, opening every file took 12.22 s with that version and 4.46 s with the second (measured under Xvfb, 2026-10-01). The second read the row of each child in one pass over the children, but the grid finds a child in a list of all its children. Thus each call still took a time that grew with the square of the number of files, and each batch of rows makes some calls. On the base commit of the fixture `interleaved`, with 20000 files, the first 2000 rows showed after 9.33 s with the second version and after 4.21 s with the list (medians of 5 runs, measured under Xvfb, 2026-10-16).

**Cost.** One signal for each batch, and nothing when nothing listens. One list that holds a reference to each row.

**5. Gives the parent that the diff compares with**, through the read-only property `parent_commit`. It reads the parent that the details grid holds, which is the parent that the parents row of a merge chose.

**Why.** The history of removed lines, and the commit that last changed a line, dig from the parent that the diff shows. For a merge, the user can choose another parent in the details grid, and the grid keeps it in a private field.

**Cost.** None. The property only reads.

**6. Wraps the lines of the commit message at the width of the pane**, and measures the height of the message again when its width changes.

**Why.** The text view of the message did not wrap. Thus one long line of a message made the content of the pane wider than the pane. The pane then showed a horizontal scroll bar at its bottom, which moved the message, the names of the files and the diffs together. A long line of a diff has its own scroll bar at the end of its file, so the operator saw the bar at the bottom as wrong. A message with lines of 400 characters made the content 2753 pixels wide, in a pane of 1200 pixels (measured under Xvfb, 2026-10-02).

A text view that wraps finds its height before it knows its width. When the pane opened, the same message got 306 pixels for 177 pixels of text, and the rows of the files started below an empty space. The view now asks for its size again after each change of its width, and it gets 177 pixels (measured in the same test).

**Cost.** A long line of a message shows on two or more lines. The lines that the author broke stay broken at the same places. Each change of the width of the pane asks for the size of the message one more time.

**7. Gives the subject line and the body of the message, and a signal when they show.** `subject_label` gives the label of the subject line, from `gitg-diff-view-commit-details.patch`. `message_view` gives the text view of the body. `message_shown` is sent after each fill of the two: when a commit shows, and when the options of the diff or the parent of a merge change.

**Why.** A search of the messages marks its matches in yellow in the list. gitrl-f also marks them in the subject line and the body of the commit that shows. The marks are Pango attributes on the label and a tag on the text of the body. Each fill of the body removes the tag, and each new commit replaces the subject, so the marks must come back after each fill. The `changed` signal of the text buffer does not tell each fill: a buffer with no text that gets no text again sends no `changed` (measured with GTK 3, 2026-10-03). Thus, after two commits with no body, the marks of the old subject would stay on the new one.

**Cost.** Two properties that only read, and one signal for each fill.

**8. Shows the total of the lines of the diff above the rows of the files.** When the diff has two files or more, a row above the first file shows a badge of the same kind as the badge of each file, the number of files, and the added and removed lines apart, for example `2 files in total (+72/-13)`. The badge counts the added and removed lines of all the files, also of the files whose rows are not made yet. `update_total()` counts the lines from the plans of part 3, which hold all the files before the first batch.

**Why.** The operator asked to see the total of the lines that a diff changes. The badge of each file gives only the lines of that file, so a commit that changes six files showed six numbers and no sum. The row is in the pane and not in the details of the commit, because the staged and the unstaged changes show the pane with no details. With one file, the total is the number on the badge of that file, so the row does not show. The badge shows only the sum, so the text gives the two counts apart. The form is that of the line counts column of the commit list. A commit that adds 476 lines and a commit that removes 476 lines have the same badge.

**Cost.** One more pass over the lines of each text file when the diff loads. A diff with two files or more is one row taller.

## gitg-diff-view-commit-details.patch

Gives the label of the subject line, through the read-only property `subject_label`.

**Why.** `gitg-diff-view.patch` gives this label to gitrl-f, which marks the matches of a search of the messages in it. The label is a private field of the template.

**Cost.** None. The property only reads.

## gitg-diff-view.ui.patch

Adds the row of the total, `grid_total`, between the message and the rows of the files. The row holds a `GitgDiffStat` and a label for the number of files. It is hidden until `gitg-diff-view.patch` fills it.

**Why.** Part 8 of `gitg-diff-view.patch` gives the cause. The badge has the same margins and the same class as the badge of a file in `ui/gitg-diff-view-file.ui`. The row starts 19 pixels from the left: the 3 pixels of the margin of the expander of a file and the 16 pixels of its arrow. Thus the badge of the total is in the same column as the badges of the files. Under Adwaita and under Yaru-MATE-light, the two badges took the columns 24 to 98 of the window (measured under Xvfb, 2026-10-07).

**Cost.** A theme that gives the arrow of an expander a width other than 16 pixels moves the badges of the files, and not the badge of the total.

## gitg-diff-stat.patch

Adds `add_lines()`, which adds the added and removed lines of a list of diff lines to the badge.

**Why.** Two badges count lines now: the badge of a file and the badge of the total. Before, `gitg-diff-view-file.patch` counted the lines in a loop of its own. One method keeps the two counts the same. It also makes the layout of the text once for each list, where the loop made it again for each line.

**Cost.** None. The badges show the same numbers.

## gitg-lanes.patch

Nine changes.

**1. Lets the caller give `Gitg.Lanes` the parents of each commit, through `set_parents_func()`.** `next()` reads the parents of a commit through `parent_ids()`, which calls that function when it is set, and reads the commit when it is not. It gives them to the two places that use them: `prepare_lanes()` and `expand_lanes()`. `Gitg.Lanes` does not own the function: the caller owns the lanes and must live longer than them. An owned function held a reference to its caller, and the two were never freed.

Under a path limit, gitrl-f shows only the commits that change the paths. It takes the parents of each one from `git log --parents`, which rewrites them to the nearest shown ancestors. libgit2 has no history simplification by path. The lanes must follow the rewritten parents, or the graph does not join from one shown commit to the next. The commit object holds its real parents, so the lanes need another source.

**2. Removes the `debug()` call at the start of `next()`.** Its arguments, the subject of the commit and its hash as text, are made for every commit even when debug output is off. On a tick of one branch of a history of 100000 commits, the lanes took 0.296 s with the call and 0.272 s without it (measured, 2026-09-25).

**3. Does not make the list of lanes for a hidden commit.** `next()` copied every lane into a new list for each commit, and the caller drops that list when `next()` returns false, which it does for a hidden commit. A hidden commit is one on the first parent line of the mainline that no ticked ref reaches. `next()` now gives null for it, as it already does for a commit that it saves as a miss. The same tick took 0.255 s with this change and the one above (measured).

**4. Reads the parents of a commit one time in `next()`.** `expand_lanes()` and `prepare_lanes()` each read them before. With no parents function, each read makes a `Ggit.CommitParents` object and a copy of the id of each parent.

**5. Changes the lane of a container in place for each row.** `LaneContainer.next()` copied its lane, then cleared the tag and the list of merges of the copy. Nothing else holds the lane of a container: `lanes_list()` gives copies to the commit, and a collapsed lane keeps only the colour and the two ids. Thus the copy was a new object for each lane of each shown row, and the old lane was freed.

**6. Does not copy the colour of a lane.** Four places replaced the colour of a lane with a copy of it, which is a new `Gitg.Color` with the same index. Nothing changes the index of a colour after `Color.next()` makes it, because `next_index()` has no caller. The renderer reads only the index, through `r`, `g` and `b`. Thus a copy and the original draw the same colour.

**7. Keeps the lanes in a `GenericArray`, not a `Gee.LinkedList`.** Each `foreach` on the `Gee.LinkedList` made an iterator object, and `next()` did four or five of them for each row. A `foreach` on a `GenericArray` is a loop on an index, with no object. `collapse_lanes()` removed a lane through its iterator, and now removes it by its index. The order of the lanes, and each insert and remove, are the same.

**8. Lets the caller give the colour of a lane, through `set_color_func()`.** A lane that starts at a commit with no lane, and a lane that the mainline reserves, take the colour that the function gives for that commit. When the function gives null, the lane takes the next colour, as upstream. As with the parents, `Gitg.Lanes` does not own the function.

**Why.** gitrl-f gives each branch a colour that it keeps. Upstream gives each new lane the next colour, so the colour of a line came from the order in which the lanes opened. The mainline reserves the first lanes, and it holds the checked-out branch. Thus a checkout of another branch changed the colours of the lines.

The lanes of a tick of every ref of a history of 100000 commits took 0.27 s before changes 4 to 7, without a window. Change 5 made this 0.23 s, and change 4 then made it 0.19 s. Change 6 then made it 0.14 s, and change 7 made it 0.09 s. Each time is the median of three runs, measured on 2026-10-16.

**Cost.** Changes 1 to 7 cost nothing. With no path limit, no parents function is set, and the lanes read the parents of the commit as upstream does. Every caller, `Gitg.CommitModel` included, reads the list only when `next()` returns true. A dump of the rows is the same before and after changes 4 to 7. For each lane of each row, the dump has the colour index, the tag, the merges and the boundary. It covered four repositories and a path limit and a text filter. It ticked every ref, one ref, half of the refs, and every ref with no mainline, then ticked again on the same history. The captures of the pixel comparison are the same before and after, at zero differing pixels.

Change 8 gives the lines that branches start colours that gitg does not give. When no colour function is set, as in `Gitg.CommitModel`, each lane takes its colour from `Color.next()`, as upstream does.

**9. Gives each lane container a number that no other container has.** The lane of the container keeps the number in `line`, and each row gets it in the copy of the lane. A collapsed lane keeps the number of its container, and the container that the expand makes gets the same number.

**Why.** gitrl-f must find all the rows of one line: the line that holds the checked-out commit is blue from that commit down, and a bend keeps the colour of the line that it leaves. The colour cannot find the rows of a line, because a branch and its remote branch share one colour object on two lines. Because the number goes through a collapse, the two parts of a collapsed line are one line.

**Cost.** One counter. The rows and their colours do not change.

## gitg-lane.patch

Adds the fields `line` and `crosses` to `Gitg.Lane`. `copy()` copies them.

**Why.** `gitg-lanes.patch` gives each lane container a number, and each row gets a copy of the lane of the container. Without the field `line`, the copy loses the number. `dup()` has no caller, so it does not copy the fields. gitrl-f sets `crosses` on each lane whose line runs past the subject of a commit in some row, which is a row where the lane is to the right of the lane of the commit. `gitg-cell-renderer-lanes.patch` reads it to space the lanes.

**Cost.** One more integer and one more flag in each lane of each row.

## resources.xml.patch

Removes two entries from the resource list of `libgitg`: `ui/gitg-authentication-dialog.ui` and `ui/gitg-sidebar.ui`.

**Why.** The authentication dialog is for remote operations, which are out of scope. `gitg-sidebar.vala` is not vendored, because the refs panel of gitrl-f does not use `Gitg.Sidebar`, so that template has no class. A resource list that names a file which is not vendored does not compile. The other entries stay in upstream's order. The `/org/gnome/gitg` prefix stays, because the vendored Vala files name these paths in their `[GtkTemplate]` attributes. The resources are internal to the gitrl-f binary, so the prefix cannot collide with the installed gitg.

**Cost.** None. gitrl-z also removes these two entries, but it sorts the list again, adds a comment, and has no patch for the file.

## gitg-color.patch

Six changes.

**1. Changes the palette.** The standard palette is `#6c3566`, `#729fcf`, `#a40000`, `#ad7fa8`, `#f37fb7` and `#fce94f`, in this order. The other colours of gitg are removed.

**Why.** `gitg-label-renderer.patch` fills the label of a local branch with a colour from this palette. `style.css` gives `#4e9a06` to the labels of remote branches, `#ce5c00` to the labels of tags and `#c4a000` to the label of the stash. `gitrlf-style.css` gives `#888a85` to the label of the uncommitted changes. With these colours in the palette, a branch label could have the colour of a label of another kind. `#8ae234`, `#fcaf3e` and `#e9b96e` are lighter shades of these colours, and are too near them. The operator selected the seven colours on a page that showed each colour of gitg and two more, `#34e2e2` and `#f37fb7`. The operator removed `#ef2929` and `#34e2e2`, and added `#fce94f`, although it is a lighter shade of the stash colour. Later, the operator kept `#204a87`, which was the first colour, for the checked-out branch only (change 6).

**2. Adds `Color.from_index()`**, which makes the colour at an index. It is the function of gitrl-z.

**Why.** gitrl-f gives each branch a colour, keeps it, and gives a line the colour of its branch. gitrl-f selects the index, so the colour cannot come from the turns of `next()`.

**3. Adds `Color.size()`**, which gives the number of colours.

**Why.** gitrl-f gives a new branch the colour that the fewest branches have. To do this, it counts each colour of the palette.

**4. Gives each colour of the palette a text tone, and adds the property `dark_text`.** The text on the label is dark when `dark_text` is true, and light when it is false.

**Why.** The operator selected the text tone of each colour on the same page. On `#729fcf`, `#ad7fa8` and `#f37fb7`, the operator selected the light text, although the dark text has more contrast.

**5. Adds `Color.use_palette()`**, which replaces the palette with a palette from gitrl-f, or puts the standard palette back when it gets null. The colour at an index wraps around the length of the palette, so that a colour made before a change to a shorter palette is a colour of the new palette.

**Why.** The Line Colours menu of gitrl-f gives six more palettes of five colours, from *A Dictionary of Color Combinations* by Sanzo Wada. The palette is in a static field with no start value. Vala sets a static field that has a start value when the class is first used, and that can come after a call to `use_palette()`.

**6. Adds `Color.head()` and the property `is_head`.** `Color.head()` makes the colour of the checked-out branch: `#204a87`, with light text. This colour is the same in each palette, and no index of a palette gives it.

**Why.** The operator asked that the checked-out branch, and no other branch, has deep blue. `#204a87` is the fill that `style.css` gives to the label of a branch. An index cannot give this colour, because other branches with that index would then have it too.

**Cost.** The lanes do not have the colours of gitg, and the standard palette has 6 colours, not 14. With more than 6 local branches, two branches have the same colour. The pixel suite finds a difference at each dot and line.

## gitg-cell-renderer-lanes.patch

Five changes.

**1. Gives the colour of the lane of the commit to the labels of that commit.**

**Why.** `gitg-label-renderer.patch` fills a branch label with the colour of its lane. Only the lane renderer knows that colour. gitrl-z has the same patch.

**2. Adds the room in front of the subject to the natural width of the cell.** This room holds the lanes up to the lane of the commit, and the labels. The natural width is never less than the width of all the lanes of the row.

**Why.** The cell draws the lanes and the labels, and then the subject to their right. gitg gives only the width of the subject as the natural width. A double click on the edge of the Subject title sets the column to the natural width of its widest row. Without this change, the end of the subject was cut by the width of the lanes and the labels.

**3. Draws a bend in the colour of the line that it leaves.** A bend is the curve between two rows from one lane to another. gitg draws each curve in the colour of the lane in the lower row. Now, when the line of the lower lane is also in the upper row, the curve has the colour of the upper lane that it comes from. When the line of the lower lane starts in the lower row, as at the second parent of a merge, the curve keeps the colour of the lower lane. The property `prev_commit` gives the commit of the upper row.

**Why.** The operator selected this. When a branch joins another line, the bend has the colour of the branch. At a merge, the bend to the merged branch has the colour of the merged branch. Thus the line of the checked-out branch is blue from the checked-out commit down, and the bend of a branch that joins it above that commit is not blue.

**4. Starts the labels and the subject of a commit just after the lane of that commit**, and not after the last lane of the row. The lanes to the right of that lane run across the labels and the subject. A lane whose line runs past a subject in any row sits a gap to the right of the lane before it. The gap is the space from the middle of a lane to the first letter of the subject, plus the width of the widest capital letter of the list font in normal or in bold weight, plus 2 pixels of clearance, plus half the width of a line. Thus a line does not touch the first letter of a subject on the lane to its left. The gap is never less than the width of one lane. A lane whose line runs past no subject sits one lane width to the right of the lane before it, as in gitg. The field `crosses` of `gitg-lane.patch` tells the two kinds apart, so a line keeps one place along all its rows. Where a lane crosses the subject, the lane is cut out 2 pixels around each letter. The line stops 2 pixels before the ink and continues after it. Where a lane crosses a label, the lane is cut out along the edge of the label, with no clearance. The line goes behind the label and shows in the 4 pixel gap between two labels in adjacent rows. To make the cut-out, the renderer draws the labels once on the layer of the lanes with the operator `DEST_OUT`. It then draws the subject 25 more times on that layer, moved by up to 2 pixels in each direction, with the same operator. The method `lane_centre` gives the middle of a lane of a row, and the hover of a line in gitrl-f uses it. This change removes the faint line from the dot of a commit to its labels, because the labels now start next to their dot.

**Why.** When two branches lie side by side, the operator could not see which commits are on which branch. Now the place where the subject starts shows the lane of the commit. The operator selected this layout on a mock-up, over a subject in the colour of its branch, a coloured mark before the subject, a fade of the other lanes on hover, and wider lanes. The operator also selected the gap, the 2 pixel clearance over 1 pixel, and that the labels start with the subject. Later, the operator removed the clearance around the labels. A 2 pixel clearance on each side filled the whole 4 pixel gap between two labels in adjacent rows, so a line hid behind a column of labels. A label is a solid shape, and its letters are already inside it. Later, the operator selected on a mock-up that a line which runs past no subject keeps the narrow place of gitg, because the gap there only moved the line away from its neighbour.

**5. Takes the room in front of the subject off the room for the subject** in a left to right layout too. gitg moved the subject right by that width but kept its full width, so the subject ran past the right edge of the column. It was cut there, under the next column, and its ellipsis was never seen. gitg took the width off only in a right to left layout.

**Why.** The operator asked for an ellipsis at the end of a subject that the column cannot show whole. In gitg the subject is the last column and fills the list, so the fault was not seen. In gitrl-f the Lines column follows the subject.

**Cost.** Changes 1 and 2 cost nothing. After change 3, the bend where a line joins another has the colour of the line that ends, not of the line that continues. The pixel suite finds a difference at each such bend. After change 4, a row with a lane to the right of its own lane starts its labels and its subject further left, and a lane whose line runs past a subject is further from the lane before it. The pixel suite finds a difference at each such row. On such a row, the labels and the subject are drawn 26 times instead of one time. A scroll through two branches side by side took a median of about 10 ms for each frame, against 4.7 ms before this change. After change 5, a subject that the column cuts ends in an ellipsis. The pixel suite finds a difference at each such row.

## gitg-label-renderer.patch

Two changes. gitrl-z has the same patch, except that gitrl-z selects the text tone of a label by its contrast with the fill.

**1. Draws the label of the checked-out branch with a pointed left end.** The text of the label starts 3 pixels after the point.

**Why.** gitg draws all branch labels in the commit list the same. Thus the list does not show which branch is checked out. The shape of the label now shows it, with no more text. The label is also deep blue, because its lane is blue from the checked-out commit down. When HEAD is detached, no label changes.

**2. Fills the label of a local branch with the colour of its lane.**

**Why.** gitg fills each label with the colour of its kind. Thus the label does not show which line of the graph it is on. The labels of remote branches, tags and the stash keep the colour of their kind, so that the kinds stay different. The text of the label is dark when the colour of the lane has `dark_text`, and light when it does not. The style class `light-fill` gives the dark text. `gitrlf-style.css` gives its colour, because `style.css` must stay byte for byte the stylesheet of gitg.

**Cost.** The checked-out label is 5 pixels wider than in gitg, and its text starts 5 pixels to the right of the text of the other labels. The labels of local branches do not have the colours of gitg. Thus the pixel suite finds a difference at each label of a local branch.
