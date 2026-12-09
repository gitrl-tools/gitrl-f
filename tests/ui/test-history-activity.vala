/*
 * This file is part of gitrl-f
 *
 * Copyright (C) 2026 alexandros filotheou <alexandros.filotheou@gmail.com>
 *
 * gitrl-f is free software: you can redistribute it and/or modify it under the
 * terms of the GNU General Public License as published by the Free Software
 * Foundation, either version 2 of the License, or (at your option) any later
 * version.
 *
 * gitrl-f is distributed in the hope that it will be useful, but WITHOUT ANY
 * WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS
 * FOR A PARTICULAR PURPOSE. See the GNU General Public License for more
 * details.
 *
 * You should have received a copy of the GNU General Public License along
 * with gitrl-f. If not, see <http://www.gnu.org/licenses/>.
 */namespace GitrlfTest
{

private static Gitrlf.Application application()
{
	var app = GLib.Application.get_default() as Gitrlf.Application;

	if (app == null)
	{
		app = new Gitrlf.Application();

		try
		{
			app.register();
		}
		catch (Error e)
		{
			Test.fail_printf("could not register: %s", e.message);
		}
	}

	return app;
}

private static void assert_fits_its_menu(Gtk.MenuItem item)
{
	int minimum;
	int natural;

	item.get_preferred_width(out minimum, out natural);

	assert_cmpint(item.get_allocated_width(), CompareOperator.GE, natural);
}

private static void assert_label_in_subject(Gitrlf.Window window)
{
	var view = window.history.paned.commit_list_view;
	var subject = window.history.paned.column_subject;
	var label = label_with(window.history.paned.unstaged_row, "Unstaged changes");
	int label_x;
	int subject_x;
	int y;

	label.translate_coordinates(view, 0, 0, out label_x, out y);
	view.convert_bin_window_to_widget_coords(subject.x_offset, 0, out subject_x, out y);

	assert_cmpint(label_x, CompareOperator.GE, subject_x);
	assert_cmpint(label_x + label.get_allocated_width(), CompareOperator.LE, subject_x + subject.width);
}

private static void assert_last_column_fills(Gitrlf.Window window)
{
	var view = window.history.paned.commit_list_view;
	var date = window.history.paned.column_date;

	var end = int.max(view.get_allocated_width(),
	                  (int)view.hadjustment.upper);

	assert_cmpint(date.width, CompareOperator.GE, date.fixed_width);
	assert_cmpint(date.x_offset + date.width, CompareOperator.EQ, end);
}

private static void assert_titles_in_line(Gitrlf.Window window)
{
	var titles = window.history.paned.titles;
	var view = window.history.paned.commit_list_view;

	for (var i = 0; i < view.get_n_columns(); i++)
	{
		assert_cmpint(titles.get_column(i).x_offset, CompareOperator.EQ, view.get_column(i).x_offset);
		assert_cmpint(titles.get_column(i).width, CompareOperator.EQ, view.get_column(i).width);
	}
}

private static Repo changes_repo() throws Error
{
	var repo = Repo.create();

	repo.commit_bytes("first", "notes", "a\n".data);
	repo.commit_bytes("second", "notes", "b\n".data);
	FileUtils.set_contents(repo.path.get_child("notes").get_path(), "c\n");
	repo.git({"add", "notes"});
	FileUtils.set_contents(repo.path.get_child("fresh").get_path(), "d\n");

	return repo;
}

private static Gtk.CheckButton check_of(Gitrlf.Window window, string short_name)
{
	return (Gtk.CheckButton)find_all(row(window.history.paned.refs_list, short_name), typeof(Gtk.CheckButton))[0];
}

private static void choose_split(Gitrlf.Window window, string from, string other)
{
	click_widget(row(window.history.paned.refs_list, from), 3);
	settle(300);

	var item = menu_item("Go to where it splits from");

	assert_nonnull(item);

	foreach (var child in ((Gtk.Menu)item.submenu).get_children())
	{
		if (((Gtk.MenuItem)child).label == other)
		{
			((Gtk.MenuItem)child).activate();
		}
	}

	((Gtk.Menu)item.get_parent()).popdown();
	settle(500);
}

private static void click_row(Gitrlf.Window window, int row, int count = 1)
{
	int x;
	int y;

	row_centre(window, row, out x, out y);
	click_at(x, y, count);
	settle(300);
}

private static void click_row_holding(Gitrlf.Window window, int row, string key)
{
	int x;
	int y;

	row_centre(window, row, out x, out y);
	click_holding(x, y, key);
	settle(300);
}

private static Gtk.Widget close_button(Gtk.SearchBar bar, Gtk.Widget field)
{
	var row = field.get_ancestor(typeof(Gtk.ScrolledWindow));

	foreach (var widget in find_all(bar, typeof(Gtk.Button)))
	{
		if (!widget.is_ancestor(row) && widget.get_mapped())
		{
			return widget;
		}
	}

	error("no close button");
}

private static bool close_to(uint8* pixel, Gdk.RGBA colour)
{
	var red = pixel[2] - colour.red * 255;
	var green = pixel[1] - colour.green * 255;
	var blue = pixel[0] - colour.blue * 255;

	return red * red + green * green + blue * blue < 48 * 48;
}

private static string column_titles(Gitrlf.Window window)
{
	var titles = new string[0];

	foreach (var column in window.history.paned.commit_list_view.get_columns())
	{
		titles += column.title;
	}

	return string.joinv(",", titles);
}

private static Repo collapse_repo() throws Error
{
	var repo = Repo.create();

	repo.commit("one");
	repo.commit("two");
	repo.branch("low");
	repo.commit("three");
	repo.commit("four");
	repo.commit("five");

	return repo;
}

private static void collapse_item(Gitrlf.Window window, string subject, string caption)
{
	right_click(window, row_of(window, subject), 0, 200);

	var item = menu_item(caption);

	assert_nonnull(item);
	item.activate();
	((Gtk.Menu)item.get_parent()).popdown();
	settle(300);
}

private static void commit_two_files(Repo repo, string subject) throws Error
{
	FileUtils.set_contents(repo.path.get_child("c").get_path(), subject + "\n");
	repo.commit_bytes(subject, "b", (subject + "\n").data);
}

private static void count_rows(Gtk.TreeView view)
{
	Gtk.TreeIter iter;

	assert_true(view.model.get_iter_first(out iter));

	do
	{
		lines_text(view, iter);
	}
	while (view.model.iter_next(ref iter));

	settle(300);
}

private static Repo counts_repo() throws Error
{
	var repo = Repo.create();
	var twelve = new StringBuilder();
	var big = new StringBuilder();

	for (var i = 0; i < 12; i++)
	{
		twelve.append("%d\n".printf(i));
	}

	for (var i = 0; i < 9999; i++)
	{
		big.append("line\n");
	}

	repo.commit_bytes("first", "file", twelve.str.data);
	repo.commit_bytes("second", "file", "x\ny\n".data);
	repo.commit_bytes("third", "file", "z\n".data);
	repo.commit_bytes("big", "big", big.str.data);

	return repo;
}

private static Repo crossed_repo() throws Error
{
	var repo = Repo.create();
	repo.commit("first");
	repo.commit("W W W");
	repo.commit("mmmmmmmmmmmm");
	repo.commit("main two");
	repo.branch("alpha");
	repo.git({"checkout", "--quiet", "-b", "side", "master~3"});
	repo.commit("side one", "side");
	repo.checkout("master");
	repo.commit("main three");

	return repo;
}

private static Gitrlf.Window crossed_window(Repo repo) throws Error
{
	var window = opened(repo, {"refs/heads/master", "refs/heads/alpha", "refs/heads/side"});

	assert_cmpstr(subjects_of(window), CompareOperator.EQ, "main three,side one,main two,mmmmmmmmmmmm,W W W,first");
	assert_cmpuint(lane_of(window, "W W W"), CompareOperator.EQ, 0);
	assert_cmpuint(lane_of(window, "side one"), CompareOperator.EQ, 1);

	return window;
}

private static bool details_shown(Gitrlf.Window window)
{
	return window.history.paned.box_details.get_mapped();
}

private static string diff_tool_record(Repo repo, Gitrlf.Window window,
                                       int row) throws Error
{
	var record = record_diff_tool(
		repo, "basename \"$LOCAL\"; cd \"$LOCAL\" && grep -r . | "
		+ "LC_ALL=C sort; echo --; basename \"$REMOTE\"; "
		+ "cd \"$REMOTE\" && grep -r . | LC_ALL=C sort");

	right_click(window, row, 1, 10);

	var item = menu_item("Open diff in difftool");

	item.activate();
	((Gtk.Menu)item.get_parent()).popdown();

	return read_record(record);
}

private static void double_click_edge(Gitrlf.Window window, int column)
{
	int x;
	int y;

	edge_of(window, column, out x, out y);
	click_at(x, y, 2);
	settle(400);
}

private static void drag_edge(Gitrlf.Window window, int column, int by)
{
	int x;
	int y;

	edge_of(window, column, out x, out y);
	drag(x, y, x + by, y);
	settle(400);
}

private static void drag_last_edge(Gitrlf.Window window, int column, int by)
{
	var fatal = Log.set_always_fatal(LogLevelFlags.LEVEL_CRITICAL);
	int x;
	int y;

	edge_of(window, column, out x, out y);
	hold_at(x, y);
	settle(200);
	point_at(x + by, y);
	settle(200);
	release_pointer();
	settle(400);
	Log.set_always_fatal(fatal);
}

private static void drag_subject_edge(Gitrlf.Window window, int by)
{
	drag_edge(window, 0, by);
}

private static void drag_title(Gtk.TreeViewColumn column, Gtk.TreeViewColumn onto)
{
	var button = column.get_button();
	var target = onto.get_button();
	var fatal = Log.set_always_fatal(LogLevelFlags.LEVEL_CRITICAL);
	int from_x;
	int to_x;
	int y;

	screen_point(button, 5, button.get_allocated_height() / 2, out from_x, out y);
	screen_point(target, 5, target.get_allocated_height() / 2, out to_x, out y);

	hold_widget(button);
	point_at(from_x, y);
	settle(200);
	point_at(to_x, y);
	settle(200);
	release_pointer();
	settle(400);
	Log.set_always_fatal(fatal);
}

private static void drain()
{
	while (Gtk.events_pending())
	{
		Gtk.main_iteration();
	}
}

private static void edge_of(Gitrlf.Window window, int column, out int x,
                            out int y)
{
	var button = window.history.paned.titles.get_column(column).get_button();

	screen_point(button, button.get_allocated_width() - 1,
	             button.get_allocated_height() / 2, out x, out y);
}

private static int entry_width(Gitrlf.Window window,
                               Gtk.TreeViewColumn column, int row)
{
	var view = window.history.paned.commit_list_view;
	Gtk.TreeIter iter;

	view.model.iter_nth_child(out iter, null, row);
	column.cell_set_cell_data(view.model, iter, false, false);

	return text_width(window, column, column.get_cells().data);
}

private static string folded(Gitrlf.Window window)
{
	var keys = new string[0];

	foreach (var widget in find_all(window.history.paned.refs_list, typeof(Gitrlf.RefsHeader)))
	{
		var header = (Gitrlf.RefsHeader)widget;

		if (!header.expanded)
		{
			keys += header.key;
		}
	}

	return string.joinv("|", keys);
}

private static void hide_line(Gitrlf.Window window, string name)
{
	var rows = window.history.rows();
	var lanes = window.history.paned.renderer_subject;

	for (var i = 0; i < rows.length; i++)
	{
		if (name in window.history.labels_for(rows[i]))
		{
			right_click(window, i, 0, (int)lanes.lane_centre(rows[i], 0));
		}
	}

	var item = menu_item("Hide line");

	assert_nonnull(item);
	item.activate();
	((Gtk.Menu)item.get_parent()).popdown();
	settle(300);
}

private static int ink_end(Gitrlf.Window window, Gtk.TreeViewColumn column,
                           int row)
{
	var view = window.history.paned.commit_list_view;
	var surface = drawn(view);
	var end = -1;
	Gdk.Rectangle area;
	int x;
	int y;

	view.get_background_area(new Gtk.TreePath.from_indices(row), column,
	                         out area);
	view.convert_bin_window_to_widget_coords(area.x, area.y, out x, out y);

	var fill = ink_of(pixel_at(surface, x + 1, y + area.height / 2));

	for (var j = y; j < y + area.height; j++)
	{
		for (var i = x; i < x + area.width; i++)
		{
			if (ink_of(pixel_at(surface, i, j)) < fill - 48)
			{
				end = int.max(end, i - x);
			}
		}
	}

	return end;
}

private static int ink_of(uint8* pixel)
{
	return pixel[0] + pixel[1] + pixel[2];
}

private static void ink_range(Cairo.ImageSurface surface, int y, out int darkest, out int lightest)
{
	darkest = 3 * 255;
	lightest = 0;

	for (var j = y - 3; j <= y + 3; j++)
	{
		for (var i = 8; i < right_end(surface, y) - 3; i++)
		{
			darkest = int.min(darkest, ink_of(pixel_at(surface, i, j)));
			lightest = int.max(lightest, ink_of(pixel_at(surface, i, j)));
		}
	}
}

private static int ink_start(Cairo.ImageSurface surface, int y)
{
	var fill = pixel_at(surface, right_end(surface, y) - 3, y);

	for (var i = 1; i < right_end(surface, y); i++)
	{
		for (var j = y - 3; j <= y + 3; j++)
		{
			if (pixel_at(surface, i - 1, j)[3] == 255 &&
			    ink_of(pixel_at(surface, i, j)) > ink_of(fill) + 48)
			{
				return i;
			}
		}
	}

	return -1;
}

private static bool is_ink(uint8* pixel)
{
	var high = uint8.max(pixel[0], uint8.max(pixel[1], pixel[2]));
	var low = uint8.min(pixel[0], uint8.min(pixel[1], pixel[2]));

	return high - low < 40 && ink_of(pixel) < 3 * 160;
}

private static Gdk.RGBA kind_fill(Gtk.StyleContext context, string kind)
{
	context.save();
	context.add_class(kind);
	var fill = (Gdk.RGBA)context.get_property("background-color", context.get_state());
	context.restore();

	return fill;
}

private static string label_fill(Gitrlf.Window window, int row, string name)
{
	int first;
	int last;

	label_span(window, row, name, out first, out last);

	var strip = row_strip(window, row, last - 3, last - 2);

	return strip.substring(strip.length / 12 * 6, 6);
}

private static void label_span(Gitrlf.Window window, int row, string name, out int first, out int last)
{
	var view = window.history.paned.commit_list_view;
	var column = view.get_column(0);
	var width = column.get_width();
	Gtk.TreeIter iter;
	int hot_x;

	first = -1;
	last = -1;

	assert_true(view.model.iter_nth_child(out iter, null, row));
	column.cell_set_cell_data(view.model, iter, false, false);

	for (var x = 0; x < width; x++)
	{
		var label = window.history.paned.renderer_subject.get_ref_at_pos(view, x, width, out hot_x);

		if (label != null && label.parsed_name.shortname == name)
		{
			first = first < 0 ? x : first;
			last = x;
		}
	}

	assert_cmpint(first, CompareOperator.GE, 0);
}

private static int label_x(Gitrlf.Window window, int row, string name)
{
	int first;
	int last;

	label_span(window, row, name, out first, out last);

	return (first + last) / 2;
}

private static string labels(Gitrlf.HistoryActivity activity, int row)
{
	return string.joinv(",", activity.labels_for(activity.rows()[row]));
}

private static Gitg.Color lane_colour(uint index)
{
	var colour = new Gitg.Color();
	colour.idx = index;

	return colour;
}

private static string[] lane_colours()
{
	var colours = new string[0];

	for (uint i = 0; i < Gitg.Color.size(); i++)
	{
		colours += rgba_of(Gitg.Color.from_index(i)).to_string();
	}

	colours += rgba_of(Gitg.Color.head()).to_string();

	return colours;
}

private static uint lane_of(Gitrlf.Window window, string subject)
{
	foreach (var commit in window.history.rows())
	{
		if (commit.get_subject() == subject)
		{
			return commit.mylane;
		}
	}

	assert_not_reached();
}

private static int left_end(Cairo.ImageSurface surface, int y)
{
	var x = 0;

	while (pixel_at(surface, x, y)[3] == 0)
	{
		x++;
	}

	return x;
}

private static void lift_hidden(Gitrlf.Window window)
{
	foreach (var widget in find_all(window.history.widget, typeof(Gtk.Button)))
	{
		if (((Gtk.Button)widget).label == "Show every commit" && widget.get_mapped())
		{
			((Gtk.Button)widget).clicked();
		}
	}

	settle(400);
}

public static int main(string[] args)
{
	Gtk.test_init(ref args);

	Test.add_func("/gitrlf/ui/history-activity/a-bend-keeps-the-colour-of-the-line-it-leaves", test_a_bend_keeps_the_colour_of_the_line_it_leaves);
	Test.add_func("/gitrlf/ui/history-activity/a-branch-keeps-its-colour-after-a-checkout-and-a-restart", test_a_branch_keeps_its_colour_after_a_checkout_and_a_restart);
	Test.add_func("/gitrlf/ui/history-activity/a-branch-keeps-the-colour-it-took-to-part-from-a-close-line", test_a_branch_keeps_the_colour_it_took_to_part_from_a_close_line);
	Test.add_func("/gitrlf/ui/history-activity/a-collapsed-run-is-kept-when-the-repository-opens-again", test_a_collapsed_run_is_kept_when_the_repository_opens_again);
	Test.add_func("/gitrlf/ui/history-activity/a-collapsed-run-shows-only-its-tip-until-it-expands", test_a_collapsed_run_shows_only_its_tip_until_it_expands);
	Test.add_func("/gitrlf/ui/history-activity/a-collapsed-tip-keeps-its-count-when-its-subject-is-cut", test_a_collapsed_tip_keeps_its_count_when_its_subject_is_cut);
	Test.add_func("/gitrlf/ui/history-activity/a-collapsed-run-opens-while-a-search-is-on", test_a_collapsed_run_opens_while_a_search_is_on);
	Test.add_func("/gitrlf/ui/history-activity/a-collapsed-tip-draws-a-ring-and-counts-its-hidden-commits", test_a_collapsed_tip_draws_a_ring_and_counts_its_hidden_commits);
	Test.add_func("/gitrlf/ui/history-activity/a-column-dragged-by-its-title-keeps-its-place", test_a_column_dragged_by_its_title_keeps_its_place);
	Test.add_func("/gitrlf/ui/history-activity/a-column-edge-pushes-the-columns-after-it-past-the-list-edge", test_a_column_edge_pushes_the_columns_after_it_past_the_list_edge);
	Test.add_func("/gitrlf/ui/history-activity/a-column-edge-slides-the-columns-after-it", test_a_column_edge_slides_the_columns_after_it);
	Test.add_func("/gitrlf/ui/history-activity/a-column-narrowed-to-its-title-pulls-the-columns-after-it-back", test_a_column_narrowed_to_its_title_pulls_the_columns_after_it_back);
	Test.add_func("/gitrlf/ui/history-activity/a-column-narrowed-by-its-title-stays-as-wide-as-its-title", test_a_column_narrowed_by_its_title_stays_as_wide_as_its_title);
	Test.add_func("/gitrlf/ui/history-activity/a-column-unticked-in-the-title-menu-stays-hidden", test_a_column_unticked_in_the_title_menu_stays_hidden);
	Test.add_func("/gitrlf/ui/history-activity/a-column-widened-by-its-title-keeps-its-width", test_a_column_widened_by_its_title_keeps_its_width);
	Test.add_func("/gitrlf/ui/history-activity/a-crossing-line-keeps-2-px-clear-of-the-letters", test_a_crossing_line_keeps_2_px_clear_of_the_letters);
	Test.add_func("/gitrlf/ui/history-activity/a-crossing-line-shows-between-stacked-labels", test_a_crossing_line_shows_between_stacked_labels);
	Test.add_func("/gitrlf/ui/history-activity/a-double-click-on-a-border-fits-the-column-to-its-left", test_a_double_click_on_a_border_fits_the_column_to_its_left);
	Test.add_func("/gitrlf/ui/history-activity/a-double-click-on-a-border-shows-the-whole-text-under-a-theme-that-pads-cells", test_a_double_click_on_a_border_shows_the_whole_text_under_a_theme_that_pads_cells);
	Test.add_func("/gitrlf/ui/history-activity/a-double-click-on-a-title-edge-keeps-the-titles-in-line", test_a_double_click_on_a_title_edge_keeps_the_titles_in_line);
	Test.add_func("/gitrlf/ui/history-activity/a-double-click-on-the-border-after-lines-gives-back-its-opening-width", test_a_double_click_on_the_border_after_lines_gives_back_its_opening_width);
	Test.add_func("/gitrlf/ui/history-activity/a-dragged-sidebar-keeps-its-width", test_a_dragged_sidebar_keeps_its_width);
	Test.add_func("/gitrlf/ui/history-activity/a-group-with-no-tick-opens-folded", test_a_group_with_no_tick_opens_folded);
	Test.add_func("/gitrlf/ui/history-activity/a-hidden-line-is-kept-when-the-repository-opens-again", test_a_hidden_line_is_kept_when_the_repository_opens_again);
	Test.add_func("/gitrlf/ui/history-activity/a-label-starts-after-the-lane-of-its-commit", test_a_label_starts_after_the_lane_of_its_commit);
	Test.add_func("/gitrlf/ui/history-activity/a-line-names-a-branch-whose-tip-the-search-hides", test_a_line_names_a_branch_whose_tip_the_search_hides);
	Test.add_func("/gitrlf/ui/history-activity/a-line-names-a-remote-branch-with-no-local-branch", test_a_line_names_a_remote_branch_with_no_local_branch);
	Test.add_func("/gitrlf/ui/history-activity/a-line-names-the-local-branches-at-or-above-the-pointer", test_a_line_names_the_local_branches_at_or_above_the_pointer);
	Test.add_func("/gitrlf/ui/history-activity/a-line-that-crosses-no-subject-sits-one-lane-from-its-neighbour", test_a_line_that_crosses_no_subject_sits_one_lane_from_its_neighbour);
	Test.add_func("/gitrlf/ui/history-activity/a-line-with-no-branch-above-it-names-none",test_a_line_with_no_branch_above_it_names_none);
	Test.add_func("/gitrlf/ui/history-activity/a-ref-ticked-by-hand-leaves-its-hidden-line", test_a_ref_ticked_by_hand_leaves_its_hidden_line);
	Test.add_func("/gitrlf/ui/history-activity/a-reopened-repository-ends-the-date-at-the-list-edge", test_a_reopened_repository_ends_the_date_at_the_list_edge);
	Test.add_func("/gitrlf/ui/history-activity/a-reopened-repository-keeps-the-widths-set-by-hand", test_a_reopened_repository_keeps_the_widths_set_by_hand);
	Test.add_func("/gitrlf/ui/history-activity/a-repository-opened-for-the-first-time-fits-its-columns-to-the-list", test_a_repository_opened_for_the_first_time_fits_its_columns_to_the_list);
	Test.add_func("/gitrlf/ui/history-activity/a-repository-opened-in-a-narrow-window-gives-the-subject-its-title-width", test_a_repository_opened_in_a_narrow_window_gives_the_subject_its_title_width);
	Test.add_func("/gitrlf/ui/history-activity/a-row-is-lit-only-once-the-user-picks-it", test_a_row_is_lit_only_once_the_user_picks_it);
	Test.add_func("/gitrlf/ui/history-activity/a-row-is-plain-until-picked-under-a-theme-that-paints-the-selection", test_a_row_is_plain_until_picked_under_a_theme_that_paints_the_selection);
	Test.add_func("/gitrlf/ui/history-activity/a-subject-starts-after-the-lane-of-its-commit", test_a_subject_starts_after_the_lane_of_its_commit);
	Test.add_func("/gitrlf/ui/history-activity/a-wider-sidebar-keeps-every-column-width", test_a_wider_sidebar_keeps_every_column_width);
	Test.add_func("/gitrlf/ui/history-activity/a-window-change-goes-to-the-last-column-alone", test_a_window_change_goes_to_the_last_column_alone);
	Test.add_func("/gitrlf/ui/history-activity/back-arrow-steps-back-from-the-full-diff", test_back_arrow_steps_back_from_the_full_diff);
	Test.add_func("/gitrlf/ui/history-activity/bottom-pane-is-hidden-at-the-start", test_bottom_pane_is_hidden_at_the_start);
	Test.add_func("/gitrlf/ui/history-activity/bottom-pane-spans-the-refs-panel-and-the-list", test_bottom_pane_spans_the_refs_panel_and_the_list);
	Test.add_func("/gitrlf/ui/history-activity/bytes-that-are-not-utf8-show-as-replacements", test_bytes_that_are_not_utf8_show_as_replacements);
	Test.add_func("/gitrlf/ui/history-activity/changes-rows-colour-their-lines-until-picked", test_changes_rows_colour_their_lines_until_picked);
	Test.add_func("/gitrlf/ui/history-activity/choosing-a-set-of-line-colours-recolours-the-lines", test_choosing_a_set_of_line_colours_recolours_the_lines);
	Test.add_func("/gitrlf/ui/history-activity/collapse-all-folds-every-run-and-expand-all-opens-them", test_collapse_all_folds_every_run_and_expand_all_opens_them);
	Test.add_func("/gitrlf/ui/history-activity/changes-rows-hide-a-count-with-no-room-in-the-lines-column", test_changes_rows_hide_a_count_with_no_room_in_the_lines_column);
	Test.add_func("/gitrlf/ui/history-activity/changes-rows-hide-the-parts-of-hidden-columns", test_changes_rows_hide_the_parts_of_hidden_columns);
	Test.add_func("/gitrlf/ui/history-activity/changes-rows-set-their-label-in-the-subject-column", test_changes_rows_set_their_label_in_the_subject_column);
	Test.add_func("/gitrlf/ui/history-activity/changes-rows-set-their-lines-under-the-lines-column", test_changes_rows_set_their_lines_under_the_lines_column);
	Test.add_func("/gitrlf/ui/history-activity/changes-rows-show-their-added-and-removed-lines", test_changes_rows_show_their_added_and_removed_lines);
	Test.add_func("/gitrlf/ui/history-activity/click-on-a-file-fills-the-window-and-escape-steps-back", test_click_on_a_file_fills_the_window_and_escape_steps_back);
	Test.add_func("/gitrlf/ui/history-activity/click-on-expand-all-fills-the-window", test_click_on_expand_all_fills_the_window);
	Test.add_func("/gitrlf/ui/history-activity/click-on-one-of-several-picks-shows-it-alone", test_click_on_one_of_several_picks_shows_it_alone);
	Test.add_func("/gitrlf/ui/history-activity/click-on-the-shown-commit-hides-the-pane", test_click_on_the_shown_commit_hides_the_pane);
	Test.add_func("/gitrlf/ui/history-activity/click-selects-and-keeps-the-pane-as-it-is", test_click_selects_and_keeps_the_pane_as_it_is);
	Test.add_func("/gitrlf/ui/history-activity/click-that-closes-a-file-keeps-the-refs-and-the-list", test_click_that_closes_a_file_keeps_the_refs_and_the_list);
	Test.add_func("/gitrlf/ui/history-activity/columns-are-subject-lines-hash-author-and-date", test_columns_are_subject_lines_hash_author_and_date);
	Test.add_func("/gitrlf/ui/history-activity/ctrl-and-shift-pick-several-rows", test_ctrl_and_shift_pick_several_rows);
	Test.add_func("/gitrlf/ui/history-activity/dates-use-gitgs-wording", test_dates_use_gitgs_wording);
	Test.add_func("/gitrlf/ui/history-activity/detached-head-label-comes-first", test_detached_head_label_comes_first);
	Test.add_func("/gitrlf/ui/history-activity/double-click-on-a-one-file-commit-keeps-the-refs-and-the-list", test_double_click_on_a_one_file_commit_keeps_the_refs_and_the_list);
	Test.add_func("/gitrlf/ui/history-activity/double-click-shows-and-hides-the-pane", test_double_click_shows_and_hides_the_pane);
	Test.add_func("/gitrlf/ui/history-activity/each-repository-keeps-its-own-column-widths", test_each_repository_keeps_its_own_column_widths);
	Test.add_func("/gitrlf/ui/history-activity/enter-on-a-one-file-commit-fills-the-window", test_enter_on_a_one_file_commit_fills_the_window);
	Test.add_func("/gitrlf/ui/history-activity/enter-shows-the-pane-at-the-middle-and-hides-it", test_enter_shows_the_pane_at_the_middle_and_hides_it);
	Test.add_func("/gitrlf/ui/history-activity/escape-closes-the-pane-then-the-search-bar", test_escape_closes_the_pane_then_the_search_bar);
	Test.add_func("/gitrlf/ui/history-activity/escape-closes-the-pane-when-nothing-has-the-focus", test_escape_closes_the_pane_when_nothing_has_the_focus);
	Test.add_func("/gitrlf/ui/history-activity/hash-column-shows-the-short-hash", test_hash_column_shows_the_short_hash);
	Test.add_func("/gitrlf/ui/history-activity/hide-line-from-a-commit-below-the-tip-hides-the-whole-line", test_hide_line_from_a_commit_below_the_tip_hides_the_whole_line);
	Test.add_func("/gitrlf/ui/history-activity/hide-line-hides-the-line-and-the-lines-that-split-off-it", test_hide_line_hides_the_line_and_the_lines_that_split_off_it);
	Test.add_func("/gitrlf/ui/history-activity/hide-line-on-a-split-hides-only-the-split", test_hide_line_on_a_split_hides_only_the_split);
	Test.add_func("/gitrlf/ui/history-activity/history-settings-keep-the-top-row", test_history_settings_keep_the_top_row);
	Test.add_func("/gitrlf/ui/history-activity/history-settings-redraw-the-list", test_history_settings_redraw_the_list);
	Test.add_func("/gitrlf/ui/history-activity/left-pane-is-never-cut-off", test_left_pane_is_never_cut_off);
	Test.add_func("/gitrlf/ui/history-activity/lines-column-holds-four-digits-a-side", test_lines_column_holds_four_digits_a_side);
	Test.add_func("/gitrlf/ui/history-activity/lines-column-is-coloured-on-the-row-selected-at-the-start", test_lines_column_is_coloured_on_the_row_selected_at_the_start);
	Test.add_func("/gitrlf/ui/history-activity/lines-column-is-plain-on-a-picked-row", test_lines_column_is_plain_on_a_picked_row);
	Test.add_func("/gitrlf/ui/history-activity/lines-column-keeps-its-counts-at-its-left-edge", test_lines_column_keeps_its_counts_at_its_left_edge);
	Test.add_func("/gitrlf/ui/history-activity/lines-column-sets-the-two-numbers-either-side-of-one-line", test_lines_column_sets_the_two_numbers_either_side_of_one_line);
	Test.add_func("/gitrlf/ui/history-activity/lines-column-shows-a-zero-as-plus-or-minus-0", test_lines_column_shows_a_zero_as_plus_or_minus_0);
	Test.add_func("/gitrlf/ui/history-activity/lines-column-shows-added-in-green-and-removed-in-red", test_lines_column_shows_added_in_green_and_removed_in_red);
	Test.add_func("/gitrlf/ui/history-activity/lines-column-shows-the-added-and-removed-lines", test_lines_column_shows_the_added_and_removed_lines);
	Test.add_func("/gitrlf/ui/history-activity/local-branch-labels-come-before-remote-ones", test_local_branch_labels_come_before_remote_ones);
	Test.add_func("/gitrlf/ui/history-activity/no-button-covers-the-full-diff", test_no_button_covers_the_full_diff);
	Test.add_func("/gitrlf/ui/history-activity/no-line-has-the-colours-of-a-remote-or-a-tag", test_no_line_has_the_colours_of_a_remote_or_a_tag);
	Test.add_func("/gitrlf/ui/history-activity/no-line-has-the-colours-of-the-stash-or-the-changes", test_no_line_has_the_colours_of_the_stash_or_the_changes);
	Test.add_func("/gitrlf/ui/history-activity/opening-another-repository-in-the-window-brings-its-own-column-widths", test_opening_another_repository_in_the_window_brings_its_own_column_widths);
	Test.add_func("/gitrlf/ui/history-activity/path-bar-and-path-notice", test_path_bar_and_path_notice);
	Test.add_func("/gitrlf/ui/history-activity/picks-are-kept-across-a-tick", test_picks_are_kept_across_a_tick);
	Test.add_func("/gitrlf/ui/history-activity/refs-filter-waits-for-enter", test_refs_filter_waits_for_enter);
	Test.add_func("/gitrlf/ui/history-activity/refs-that-cannot-be-read-leave-no-old-rows", test_refs_that_cannot_be_read_leave_no_old_rows);
	Test.add_func("/gitrlf/ui/history-activity/right-click-on-a-label-copies-its-name", test_right_click_on_a_label_copies_its_name);
	Test.add_func("/gitrlf/ui/history-activity/right-click-on-the-hash-copies-the-full-hash", test_right_click_on_the_hash_copies_the_full_hash);
	Test.add_func("/gitrlf/ui/history-activity/copy-hash-copies-every-pick", test_copy_hash_copies_every_pick);
	Test.add_func("/gitrlf/ui/history-activity/copy-name-copies-the-labels-of-every-pick", test_copy_name_copies_the_labels_of_every_pick);
	Test.add_func("/gitrlf/ui/history-activity/row-is-drawn-before-its-diff-is-built", test_row_is_drawn_before_its_diff_is_built);
	Test.add_func("/gitrlf/ui/history-activity/selection-is-kept-across-a-tick", test_selection_is_kept_across_a_tick);
	Test.add_func("/gitrlf/ui/history-activity/selection-with-the-pane-hidden-builds-no-diff", test_selection_with_the_pane_hidden_builds_no_diff);
	Test.add_func("/gitrlf/ui/history-activity/show-line-in-the-refs-panel-brings-back-its-line", test_show_line_in_the_refs_panel_brings_back_its_line);
	Test.add_func("/gitrlf/ui/history-activity/show-on-the-note-brings-back-every-hidden-line", test_show_on_the_note_brings_back_every_hidden_line);
	Test.add_func("/gitrlf/ui/history-activity/sidebar-fits-every-ref-up-to-fifty-characters", test_sidebar_fits_every_ref_up_to_fifty_characters);
	Test.add_func("/gitrlf/ui/history-activity/sidebar-layout", test_sidebar_layout);
	Test.add_func("/gitrlf/ui/history-activity/sidebar-position-is-kept", test_sidebar_position_is_kept);
	Test.add_func("/gitrlf/ui/history-activity/summary-counts-rows-of-commits", test_summary_counts_rows_of_commits);
	Test.add_func("/gitrlf/ui/history-activity/the-branch-labels-on-a-commit-take-the-colour-of-its-line", test_the_branch_labels_on_a_commit_take_the_colour_of_its_line);
	Test.add_func("/gitrlf/ui/history-activity/the-branch-labels-take-the-text-tone-of-their-fill", test_the_branch_labels_take_the_text_tone_of_their_fill);
	Test.add_func("/gitrlf/ui/history-activity/the-checked-out-colour-is-the-blue-of-a-branch", test_the_checked_out_colour_is_the_blue_of_a_branch);
	Test.add_func("/gitrlf/ui/history-activity/the-checked-out-label-has-a-pointed-end", test_the_checked_out_label_has_a_pointed_end);
	Test.add_func("/gitrlf/ui/history-activity/the-checked-out-label-offers-no-hide-line", test_the_checked_out_label_offers_no_hide_line);
	Test.add_func("/gitrlf/ui/history-activity/the-checked-out-label-text-starts-after-the-slope", test_the_checked_out_label_text_starts_after_the_slope);
	Test.add_func("/gitrlf/ui/history-activity/the-commit-menu-browses-no-files-for-several-picks", test_the_commit_menu_browses_no_files_for_several_picks);
	Test.add_func("/gitrlf/ui/history-activity/the-commit-menu-browses-the-files-of-its-commit", test_the_commit_menu_browses_the_files_of_its_commit);
	Test.add_func("/gitrlf/ui/history-activity/the-commit-menu-fits-the-merge-item", test_the_commit_menu_fits_the_merge_item);
	Test.add_func("/gitrlf/ui/history-activity/the-commit-menu-leaves-out-the-rows-between-picks", test_the_commit_menu_leaves_out_the_rows_between_picks);
	Test.add_func("/gitrlf/ui/history-activity/the-commit-menu-lists-the-branches-and-tags-with-it", test_the_commit_menu_lists_the_branches_and_tags_with_it);
	Test.add_func("/gitrlf/ui/history-activity/the-commit-menu-names-the-first-tag", test_the_commit_menu_names_the_first_tag);
	Test.add_func("/gitrlf/ui/history-activity/the-commit-menu-names-the-merge-that-brought-it-in", test_the_commit_menu_names_the_merge_that_brought_it_in);
	Test.add_func("/gitrlf/ui/history-activity/the-commit-menu-offers-the-diff-only-on-hidden-picks", test_the_commit_menu_offers_the_diff_only_on_hidden_picks);
	Test.add_func("/gitrlf/ui/history-activity/the-commit-menu-opens-in-the-diff-tool-of-git", test_the_commit_menu_opens_in_the_diff_tool_of_git);
	Test.add_func("/gitrlf/ui/history-activity/the-commit-menu-opens-on-every-column", test_the_commit_menu_opens_on_every_column);
	Test.add_func("/gitrlf/ui/history-activity/the-commit-menu-opens-one-commit-when-no-store-can-be-made", test_the_commit_menu_opens_one_commit_when_no_store_can_be_made);
	Test.add_func("/gitrlf/ui/history-activity/the-commit-menu-opens-several-picks-as-one-diff", test_the_commit_menu_opens_several_picks_as_one_diff);
	Test.add_func("/gitrlf/ui/history-activity/the-commit-menu-outside-the-picks-opens-its-commit", test_the_commit_menu_outside_the_picks_opens_its_commit);
	Test.add_func("/gitrlf/ui/history-activity/the-commit-menu-reports-a-difftool-that-fails", test_the_commit_menu_reports_a_difftool_that_fails);
	Test.add_func("/gitrlf/ui/history-activity/the-commit-menu-shows-the-diff-of-the-picks", test_the_commit_menu_shows_the_diff_of_the_picks);
	Test.add_func("/gitrlf/ui/history-activity/the-commit-menu-widens-for-a-long-first-tag", test_the_commit_menu_widens_for_a_long_first_tag);
	Test.add_func("/gitrlf/ui/history-activity/the-hidden-line-note-has-a-warm-background", test_the_hidden_line_note_has_a_warm_background);
	Test.add_func("/gitrlf/ui/history-activity/the-last-column-edge-stays-at-the-list-edge", test_the_last_column_edge_stays_at_the_list_edge);
	Test.add_func("/gitrlf/ui/history-activity/the-last-shown-column-edge-stays-when-the-last-column-is-hidden", test_the_last_shown_column_edge_stays_when_the_last_column_is_hidden);
	Test.add_func("/gitrlf/ui/history-activity/the-last-row-scrolls-into-view-under-the-titles", test_the_last_row_scrolls_into_view_under_the_titles);
	Test.add_func("/gitrlf/ui/history-activity/the-ref-menu-goes-to-where-two-refs-split", test_the_ref_menu_goes_to_where_two_refs_split);
	Test.add_func("/gitrlf/ui/history-activity/the-row-under-the-pointer-is-tinted-before-it-is-picked", test_the_row_under_the_pointer_is_tinted_before_it_is_picked);
	Test.add_func("/gitrlf/ui/history-activity/the-search-bars-meet-without-a-border", test_the_search_bars_meet_without_a_border);
	Test.add_func("/gitrlf/ui/history-activity/the-subject-edge-follows-the-pointer-in-a-list-too-narrow-for-the-columns", test_the_subject_edge_follows_the_pointer_in_a_list_too_narrow_for_the_columns);
	Test.add_func("/gitrlf/ui/history-activity/the-subject-edge-slides-the-columns-after-it", test_the_subject_edge_slides_the_columns_after_it);
	Test.add_func("/gitrlf/ui/history-activity/the-subject-ends-in-an-ellipsis-inside-its-column", test_the_subject_ends_in_an_ellipsis_inside_its_column);
	Test.add_func("/gitrlf/ui/history-activity/a-narrower-window-scrolls-the-columns-sideways", test_a_narrower_window_scrolls_the_columns_sideways);
	Test.add_func("/gitrlf/ui/history-activity/the-title-menu-keeps-the-last-column-shown", test_the_title_menu_keeps_the_last_column_shown);
	Test.add_func("/gitrlf/ui/history-activity/the-titles-show-when-the-list-is-wider-than-its-columns", test_the_titles_show_when_the_list_is_wider_than_its_columns);
	Test.add_func("/gitrlf/ui/history-activity/the-titles-sit-above-the-changes-rows-in-line-with-the-columns", test_the_titles_sit_above_the_changes_rows_in_line_with_the_columns);
	Test.add_func("/gitrlf/ui/history-activity/tick-at-the-very-top-stays-at-the-top", test_tick_at_the_very_top_stays_at_the_top);
	Test.add_func("/gitrlf/ui/history-activity/tick-keeps-the-top-row-in-place", test_tick_keeps_the_top_row_in_place);
	Test.add_func("/gitrlf/ui/history-activity/ticks-given-at-the-start-are-not-kept", test_ticks_given_at_the_start_are_not_kept);
	Test.add_func("/gitrlf/ui/history-activity/two-quick-ticks-keep-the-top-row", test_two_quick_ticks_keep_the_top_row);
	Test.add_func("/gitrlf/ui/history-activity/two-refs-that-share-no-commit-say-so", test_two_refs_that_share_no_commit_say_so);
	Test.add_func("/gitrlf/ui/history-activity/untick-of-the-top-row-puts-the-next-shown-row-at-the-top", test_untick_of_the_top_row_puts_the_next_shown_row_at_the_top);
	Test.add_func("/gitrlf/ui/history-activity/where-two-refs-split-can-be-hidden-by-the-filter", test_where_two_refs_split_can_be_hidden_by_the_filter);
	Test.add_func("/gitrlf/ui/history-activity/window-jump-shows-the-tip-in-a-scrolled-list", test_window_jump_shows_the_tip_in_a_scrolled_list);
	Test.add_func("/gitrlf/ui/history-activity/window-jump-ticks-an-unticked-ref-and-selects-its-tip", test_window_jump_ticks_an_unticked_ref_and_selects_its_tip);
	Test.add_func("/gitrlf/ui/history-activity/window-labels-only-ticked-refs", test_window_labels_only_ticked_refs);
	Test.add_func("/gitrlf/ui/history-activity/window-with-nothing-ticked-shows-the-empty-notice", test_window_with_nothing_ticked_shows_the_empty_notice);

	return Test.run();
}

private static Gtk.Border line(Gtk.Widget close)
{
	var box = ((Gtk.Bin)close.get_ancestor(typeof(Gtk.Revealer))).get_child();

	return box.get_style_context().get_border(box.get_state_flags());
}

private static string line_hex(Gitrlf.Window window, string subject)
{
	foreach (var commit in window.history.rows())
	{
		if (commit.get_subject() == subject)
		{
			var colour = commit.lane.color;

			return "%02x%02x%02x".printf((uint)Math.round(colour.r * 255), (uint)Math.round(colour.g * 255), (uint)Math.round(colour.b * 255));
		}
	}

	assert_not_reached();
}

private static int line_left(Cairo.ImageSurface surface, Gdk.Rectangle row, string hex)
{
	for (var i = row.x; i < row.x + row.width; i++)
	{
		if ("%06x".printf(*(uint32*)pixel_at(surface, i, row.y) & 0xffffff) == hex)
		{
			return i;
		}
	}

	return -1;
}

private static string? line_tip(Gitrlf.Window window, int row, uint lane, double down)
{
	var view = window.history.paned.commit_list_view;
	var lanes = window.history.paned.renderer_subject;
	Gdk.Rectangle area;
	int origin_x;
	int origin_y;

	view.get_background_area(new Gtk.TreePath.from_indices(row), view.get_column(0), out area);
	view.get_bin_window().get_origin(out origin_x, out origin_y);
	point_at(origin_x + area.x + (int)lanes.lane_centre(window.history.rows()[row], lane), origin_y + area.y + (int)(area.height * down));
	settle(1000);

	foreach (var toplevel in Gtk.Window.list_toplevels())
	{
		if (toplevel.get_type().name() == "GtkTooltipWindow" && toplevel.visible)
		{
			return ((Gtk.Label)find_all(toplevel, typeof(Gtk.Label))[0]).label;
		}
	}

	return null;
}

private static Gdk.Rectangle lines_cell(Gitrlf.Window window,
                                        Gtk.Widget? row, int index)
{
	var view = window.history.paned.commit_list_view;
	var column = view.get_column(1);
	var cell = column.get_cells().nth_data(index);
	Gdk.Rectangle area;
	int start;
	int width;
	int x;
	int y;

	view.get_cell_area(new Gtk.TreePath.first(), column, out area);
	column.cell_get_position(cell, out start, out width);
	view.convert_bin_window_to_widget_coords(area.x + start, area.y, out x,
	                                         out y);
	view.translate_coordinates(view.get_parent(), x, y, out x, out y);

	if (row != null)
	{
		row.translate_coordinates(view.get_parent(), 0, 0, out start,
		                          out y);
		area.height = row.get_allocated_height();
	}

	return Gdk.Rectangle() {
		x = x, y = y, width = width, height = area.height
	};
}

private static string lines_ink(Gitrlf.Window window, Gtk.Widget? row)
{
	var surface = drawn(window.history.paned.commit_list_view.get_parent());
	var data = (uint8*)surface.get_data();
	var stride = surface.get_stride();
	var edge = surface.get_width();
	var last = lines_cell(window, row, 1);
	var back = data + (last.y + last.height / 2) * stride
	           + (int.min(last.x + last.width, edge) - 2) * 4;
	var spans = new string[0];

	for (var index = 0; index < 2; index++)
	{
		var cell = lines_cell(window, row, index);
		var end = int.min(cell.x + cell.width, edge);
		var strongest = 0;
		var left = -1;
		var right = -1;

		for (var pass = 0; pass < 2; pass++)
		{
			for (var j = cell.y; j < cell.y + cell.height; j++)
			{
				for (var i = cell.x; i < end; i++)
				{
					var pixel = data + j * stride + i * 4;
					var contrast = ((int)pixel[0] - back[0]).abs()
					               + ((int)pixel[1] - back[1]).abs()
					               + ((int)pixel[2] - back[2]).abs();

					if (pass == 0)
					{
						strongest = int.max(strongest, contrast);
					}
					else if (contrast * 2 > strongest && strongest > 0)
					{
						left = left < 0 ? i : int.min(left, i);
						right = int.max(right, i);
					}
				}
			}
		}

		spans += left < 0 ? "none" : "%d-%d".printf(left, right);
	}

	return string.joinv(",", spans);
}

private static string lines_tint(Gitrlf.Window window, Gtk.Widget row,
                                 int index)
{
	var view = window.history.paned.commit_list_view;

	return tint_in(drawn(view.get_parent()), lines_cell(window, row, index),
	               view.get_style_context());
}

private static string lines_text(Gtk.TreeView view, Gtk.TreeIter iter)
{
	var column = view.get_column(1);
	var text = "";

	for (var i = 0; i < 300 && text.replace(",", "") == ""; i++)
	{
		string[] pieces = {};

		settle(10);
		column.cell_set_cell_data(view.model, iter, false, false);

		foreach (var cell in column.get_cells())
		{
			pieces += ((Gtk.CellRendererText)cell).text ?? "";
		}

		text = string.joinv(",", pieces);
	}

	return text;
}

private static bool only_details_shown(Gitrlf.Window window)
{
	return details_shown(window) && !window.history.paned.commit_list_view.get_mapped() && !window.history.paned.refs_list.get_mapped();
}

private static Gitrlf.Window opened(Repo repo, string[] ticked, string[] paths = {}) throws Error
{
	var ticks = new Gee.HashSet<string>();

	foreach (var name in ticked)
	{
		ticks.add(name);
	}

	var window = new Gitrlf.Window(application());
	window.open_repository(Gitrlf.Application.discover_repository(repo.path), ticks, paths, repo.path);
	window.show();
	drain();

	return window;
}

private static Gee.List<string> painted(Gitrlf.Window window, out ulong handler)
{
	var tops = new Gee.ArrayList<string>();

	handler = window.history.paned.commit_list_view.get_frame_clock().after_paint.connect(() => {
		tops.add(top_row(window));
	});

	return tops;
}

private static string picked(Gitrlf.Window window)
{
	var names = new string[0];

	foreach (var commit in window.history.picks())
	{
		names += commit.get_subject();
	}

	return string.joinv(",", names);
}

private static Repo picks_repo() throws Error
{
	var repo = Repo.create();

	repo.commit("first", "a");
	repo.commit("second", "a");
	repo.commit("third", "b");
	repo.commit("fourth", "a");

	return repo;
}

private static Cairo.ImageSurface pill_of(Gitg.Repository repository, Gtk.Widget widget, string name, Gitg.Color lane, int width, int height) throws Error
{
	var font = widget.get_style_context().get_font(Gtk.StateFlags.NORMAL);
	var labels = new SList<Gitg.Ref>();
	var surface = new Cairo.ImageSurface(Cairo.Format.ARGB32, width, height);
	Gdk.Rectangle area = { 0, 0, width, height };

	labels.append(repository.lookup_reference(name));
	Gitg.LabelRenderer.draw(widget, font, new Cairo.Context(surface), labels, area, lane);
	surface.flush();

	return surface;
}

private static uint8* pixel_at(Cairo.ImageSurface surface, int x, int y)
{
	return (uint8*)surface.get_data() + y * surface.get_stride() + x * 4;
}

private static void point_at_row(Gitrlf.Window window, int row)
{
	int x;
	int y;

	row_centre(window, row, out x, out y);
	point_at(x, y);
	settle(300);
}

private static File record_file_manager(Repo repo) throws Error
{
	var record = File.new_for_path(repo.path.get_path() + ".folder");
	var config = Environment.get_user_config_dir();
	var applications = Path.build_filename(Environment.get_user_data_dir(),
	                                       "applications");
	var script = Path.build_filename(applications, "record-folder");

	DirUtils.create_with_parents(config, 0700);
	DirUtils.create_with_parents(applications, 0700);
	FileUtils.set_contents(script,
		"#!/bin/sh\n"
		+ "{ cd \"$1\" && pwd && grep -r . | LC_ALL=C sort; } > '%s.part' "
		.printf(record.get_path())
		+ "&& mv '%s.part' '%s'\n"
		.printf(record.get_path(), record.get_path()));
	FileUtils.chmod(script, 0700);
	FileUtils.set_contents(
		Path.build_filename(applications, "record-folder.desktop"),
		"[Desktop Entry]\nType=Application\nName=Record folder\n"
		+ "Exec=%s %%f\nMimeType=inode/directory;\n".printf(script));
	FileUtils.set_contents(Path.build_filename(config, "mimeapps.list"),
	                       "[Default Applications]\n"
	                       + "inode/directory=record-folder.desktop\n");

	return record;
}

private static Gdk.RGBA rgba_of(Gitg.Color colour)
{
	return { colour.r, colour.g, colour.b, 1 };
}

private static void right_click(Gitrlf.Window window, int row, int column, int x)
{
	var view = window.history.paned.commit_list_view;
	Gdk.Rectangle cell;
	int origin_x;
	int origin_y;

	view.get_background_area(new Gtk.TreePath.from_indices(row), view.get_column(column), out cell);
	view.get_bin_window().get_origin(out origin_x, out origin_y);

	click_at(origin_x + cell.x + x, origin_y + cell.y + cell.height / 2, 1, 3);
	settle(300);
}

private static int right_end(Cairo.ImageSurface surface, int y)
{
	var x = surface.get_width() - 1;

	while (pixel_at(surface, x, y)[3] == 0)
	{
		x--;
	}

	return x;
}

private static Gdk.Rectangle row_box(Gitrlf.Window window, int row)
{
	var view = window.history.paned.commit_list_view;
	Gdk.Rectangle area;
	int x;
	int y;

	view.get_background_area(new Gtk.TreePath.from_indices(row), view.get_column(0), out area);
	view.convert_bin_window_to_widget_coords(area.x, area.y, out x, out y);

	return { x, y, area.width, area.height };
}

private static void row_centre(Gitrlf.Window window, int row, out int x, out int y)
{
	var view = window.history.paned.commit_list_view;
	Gdk.Rectangle cell;

	view.get_cell_area(new Gtk.TreePath.from_indices(row), view.get_column(0), out cell);
	view.get_bin_window().get_origin(out x, out y);

	x += cell.x + cell.width / 2;
	y += cell.y + cell.height / 2;
}

private static int row_of(Gitrlf.Window window, string subject)
{
	var rows = window.history.rows();

	for (var i = 0; i < rows.length; i++)
	{
		if (rows[i].get_subject() == subject)
		{
			return i;
		}
	}

	error("no row %s", subject);
}

private static string row_pixel(Gitrlf.Window window, int row, int x)
{
	var view = window.history.paned.commit_list_view;
	var surface = new Cairo.ImageSurface(Cairo.Format.RGB24, view.get_allocated_width(), view.get_allocated_height());
	Gdk.Rectangle area;
	int origin_x;
	int origin_y;

	view.draw(new Cairo.Context(surface));
	surface.flush();
	view.get_background_area(new Gtk.TreePath.from_indices(row), view.get_column(0), out area);
	view.convert_bin_window_to_widget_coords(area.x, area.y, out origin_x, out origin_y);

	return "%06x".printf(*(uint32*)pixel_at(surface, origin_x + x, origin_y + area.height / 2) & 0xffffff);
}

private static string row_strip(Gitrlf.Window window, int row, int from, int to)
{
	var view = window.history.paned.commit_list_view;
	var surface = new Cairo.ImageSurface(Cairo.Format.RGB24, view.get_allocated_width(), view.get_allocated_height());
	var text = new StringBuilder();
	Gdk.Rectangle area;
	int x;
	int y;

	view.draw(new Cairo.Context(surface));
	surface.flush();
	view.get_background_area(new Gtk.TreePath.from_indices(row), view.get_column(0), out area);
	view.convert_bin_window_to_widget_coords(area.x, area.y, out x, out y);

	var data = (uint8*)surface.get_data();

	for (var j = y; j < y + area.height; j++)
	{
		for (var i = x + from; i < x + to; i++)
		{
			text.append("%06x".printf(*(uint32*)(data + j * surface.get_stride() + i * 4) & 0xffffff));
		}
	}

	return text.str;
}

private static int screen_ink(Gtk.Widget widget)
{
	var pixbuf = Gdk.pixbuf_get_from_window(widget.get_window(), 0, 0,
	                                        widget.get_allocated_width(),
	                                        widget.get_allocated_height());
	var pixels = pixbuf.get_pixels_with_length();
	var count = 0;

	for (var y = 0; y < pixbuf.height; y++)
	{
		for (var x = 0; x < pixbuf.width; x++)
		{
			var pixel = y * pixbuf.rowstride + x * pixbuf.n_channels;

			if (pixels[pixel] + pixels[pixel + 1] + pixels[pixel + 2] < 3 * 160)
			{
				count++;
			}
		}
	}

	return count;
}

private static bool scrolls_sideways(Gitrlf.Window window)
{
	var adjustment = window.history.paned.commit_list_view.hadjustment;

	return adjustment.upper > adjustment.page_size;
}

private static void settle(int milliseconds)
{
	for (var i = 0; i < milliseconds / 10; i++)
	{
		drain();
		Thread.usleep(10000);
	}
}

private static Repo side_branch() throws Error
{
	var repo = Repo.create();

	for (var i = 0; i < 50; i++)
	{
		repo.commit("base %d".printf(i));
	}

	repo.git({"checkout", "--quiet", "-b", "side"});

	for (var i = 0; i < 10; i++)
	{
		repo.commit("side %d".printf(i), "side");
	}

	repo.checkout("master");

	for (var i = 0; i < 10; i++)
	{
		repo.commit("tail %d".printf(i));
	}

	repo.git({"checkout", "--quiet", "-b", "newer"});

	for (var i = 0; i < 3; i++)
	{
		repo.commit("newer %d".printf(i), "newer");
	}

	repo.checkout("master");

	return repo;
}

private static int slope_end(Cairo.ImageSurface surface, int y)
{
	var top = 0;

	while (pixel_at(surface, right_end(surface, y) / 2, top)[3] < 255)
	{
		top++;
	}

	var x = 0;

	while (pixel_at(surface, x, top)[3] < 255)
	{
		x++;
	}

	return x;
}

private static string subjects_of(Gitrlf.Window window)
{
	var names = new string[0];

	foreach (var commit in window.history.rows())
	{
		names += commit.get_subject();
	}

	return string.joinv(",", names);
}

private static void test_a_bend_keeps_the_colour_of_the_line_it_leaves()
{
	try
	{
		var repo = Repo.create();
		repo.commit("initial");
		repo.branch("fix");
		repo.commit("fix typo");
		repo.checkout("fix");
		repo.commit("tidy docs", "fix");
		repo.git({"checkout", "--quiet", "-b", "feature", "master"});
		repo.commit("add parser", "feature");
		repo.checkout("master");

		var window = opened(repo, {"refs/heads/master", "refs/heads/feature", "refs/heads/fix"});

		assert_cmpstr(subjects_of(window), CompareOperator.EQ, "add parser,tidy docs,fix typo,initial");
		assert_false("204a87" in row_strip(window, 0, 0, 32));
		assert_true("6c3566" in row_strip(window, 1, 0, 16));
		assert_false("204a87" in row_strip(window, 1, 0, 32));
		assert_true("204a87" in row_strip(window, 2, 0, 16));
		assert_true("729fcf" in row_strip(window, 3, 0, 32));

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_branch_keeps_its_colour_after_a_checkout_and_a_restart()
{
	try
	{
		var repo = Repo.create();
		repo.commit("base");
		repo.git({"checkout", "--quiet", "-b", "beta"});
		repo.commit("beta one", "beta");
		repo.git({"checkout", "--quiet", "-b", "gamma", "master"});
		repo.commit("gamma one", "gamma");

		var window = opened(repo, {"refs/heads/master", "refs/heads/beta", "refs/heads/gamma"});
		var beta = line_hex(window, "beta one");

		assert_cmpstr(line_hex(window, "gamma one"), CompareOperator.EQ, "204a87");
		assert_cmpstr(beta, CompareOperator.NE, "204a87");

		repo.checkout("beta");
		window.history.refresh();
		drain();

		var gamma = line_hex(window, "gamma one");

		assert_cmpstr(line_hex(window, "beta one"), CompareOperator.EQ, "204a87");
		assert_cmpstr(gamma, CompareOperator.NE, "204a87");
		assert_cmpstr(gamma, CompareOperator.NE, beta);

		repo.checkout("gamma");
		window.history.refresh();
		drain();

		assert_cmpstr(line_hex(window, "beta one"), CompareOperator.EQ, beta);
		assert_cmpstr(line_hex(window, "gamma one"), CompareOperator.EQ, "204a87");

		repo.git({"checkout", "--quiet", "--detach", "master"});
		window.history.refresh();
		drain();

		assert_cmpstr(line_hex(window, "beta one"), CompareOperator.EQ, beta);
		assert_cmpstr(line_hex(window, "gamma one"), CompareOperator.EQ, gamma);

		window.destroy();
		repo.git({"checkout", "--quiet", "-b", "alpha", "master"});
		repo.commit("alpha one", "alpha");
		repo.git({"checkout", "--quiet", "--detach", "master"});
		window = opened(repo, {"refs/heads/master", "refs/heads/alpha", "refs/heads/beta", "refs/heads/gamma"});

		var alpha = line_hex(window, "alpha one");

		assert_cmpstr(line_hex(window, "beta one"), CompareOperator.EQ, beta);
		assert_cmpstr(line_hex(window, "gamma one"), CompareOperator.EQ, gamma);
		assert_cmpstr(alpha, CompareOperator.NE, beta);
		assert_cmpstr(alpha, CompareOperator.NE, gamma);

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_branch_keeps_the_colour_it_took_to_part_from_a_close_line()
{
	try
	{
		var repo = Repo.create();
		repo.commit("base");
		repo.git({"checkout", "--quiet", "-b", "alpha"});
		repo.commit("alpha one", "alpha");
		repo.git({"checkout", "--quiet", "-b", "beta", "master"});
		repo.commit("beta one", "beta");
		repo.checkout("alpha");
		repo.commit("alpha two", "alpha");
		repo.checkout("beta");
		repo.commit("beta two", "beta");
		repo.git({"checkout", "--quiet", "--detach", "master"});

		var state = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.history");
		var path = Gitrlf.Repository.open(Gitrlf.Application.discover_repository(repo.path)).get_location().get_path();
		var pairs = new VariantBuilder(new VariantType("a{si}"));
		var saved = new VariantDict(null);

		pairs.add("{si}", "alpha", 3);
		pairs.add("{si}", "beta", 3);
		saved.insert_value(path, pairs.end());
		state.set_value("branch-colours", saved.end());

		var window = opened(repo, {"refs/heads/master", "refs/heads/alpha", "refs/heads/beta"});
		var lower = subjects_of(window).index_of("alpha one") > subjects_of(window).index_of("beta one") ? "alpha" : "beta";
		var parted = line_hex(window, lower + " one");

		assert_cmpstr(line_hex(window, "alpha one"), CompareOperator.NE, line_hex(window, "beta one"));

		window.destroy();
		window = opened(repo, {"refs/heads/master", "refs/heads/" + lower});

		assert_cmpstr(line_hex(window, lower + " one"), CompareOperator.EQ, parted);

		window.destroy();
		state.reset("branch-colours");
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_collapsed_run_is_kept_when_the_repository_opens_again()
{
	try
	{
		var state = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.history");
		var repo = collapse_repo();
		var location = Gitrlf.Application.discover_repository(repo.path);
		var window = new Gitrlf.Window(application());

		window.open_repository(location, null, {}, repo.path);
		window.show();
		drain();

		collapse_item(window, "five", "Collapse 2 commits");
		window.destroy();

		window = new Gitrlf.Window(application());
		window.open_repository(location, null, {}, repo.path);
		window.show();
		drain();

		assert_cmpstr(subjects_of(window), CompareOperator.EQ, "five,two,one");

		window.destroy();
		repo.commit("six");

		window = new Gitrlf.Window(application());
		window.open_repository(location, null, {}, repo.path);
		window.show();
		drain();

		assert_cmpstr(subjects_of(window), CompareOperator.EQ, "six,five,four,three,two,one");

		state.reset("ticks");
		state.reset("collapsed-runs");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_collapsed_run_opens_while_a_search_is_on()
{
	try
	{
		var repo = collapse_repo();
		var window = opened(repo, {"refs/heads/master", "refs/heads/low"});
		var history = window.history;
		var whole = "five,four,three,two,one";

		collapse_item(window, "five", "Collapse 2 commits");
		history.search_visible = true;
		history.search_field.text = "three";
		history.search_field.activate();
		settle(400);

		assert_cmpstr(subjects_of(window), CompareOperator.EQ, whole);
		assert_cmpstr(history.search_count, CompareOperator.EQ, "1 match");

		history.search_field.text = "";
		history.search_field.activate();
		settle(400);

		assert_cmpstr(subjects_of(window), CompareOperator.EQ, "five,two,one");

		history.apply_filter("three", false);
		drain();

		assert_cmpstr(subjects_of(window), CompareOperator.EQ, whole);

		history.lift_filter();
		drain();

		assert_cmpstr(subjects_of(window), CompareOperator.EQ, "five,two,one");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_collapsed_run_shows_only_its_tip_until_it_expands()
{
	try
	{
		var repo = collapse_repo();
		var window = opened(repo, {"refs/heads/master", "refs/heads/low"});

		collapse_item(window, "five", "Collapse 2 commits");

		assert_cmpstr(subjects_of(window), CompareOperator.EQ, "five,two,one");

		collapse_item(window, "five", "Expand 2 commits");

		assert_cmpstr(subjects_of(window), CompareOperator.EQ, "five,four,three,two,one");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_collapsed_tip_draws_a_ring_and_counts_its_hidden_commits()
{
	try
	{
		var repo = collapse_repo();
		var window = opened(repo, {"refs/heads/master", "refs/heads/low"});
		var view = window.history.paned.commit_list_view;
		var lanes = window.history.paned.renderer_subject;
		var tip = window.history.rows()[0];
		var centre = (int)lanes.lane_centre(tip, tip.mylane);
		var hex = line_hex(window, "five");
		Gtk.TreeIter iter;

		assert_cmpstr(row_pixel(window, 0, centre), CompareOperator.EQ, hex);

		collapse_item(window, "five", "Collapse 2 commits");

		assert_cmpstr(row_pixel(window, 0, centre), CompareOperator.NE, hex);
		assert_cmpstr(row_pixel(window, 0, centre + (int)lanes.dot_width / 2 - 2), CompareOperator.EQ, hex);

		assert_true(view.model.get_iter_first(out iter));
		view.get_column(0).cell_set_cell_data(view.model, iter, false, false);

		assert_cmpuint(lanes.folded, CompareOperator.EQ, 2);
		assert_cmpstr(lanes.text, CompareOperator.EQ, "five");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_collapsed_tip_keeps_its_count_when_its_subject_is_cut()
{
	try
	{
		var state = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.window");
		var repo = Repo.create();
		var long_subject = "two " + string.nfill(400, 'x');

		repo.commit("one");
		repo.commit(long_subject);
		repo.branch("low");
		repo.commit("three");

		state.set_value("size", new Variant("(ii)", 1180, 600));

		var window = opened(repo, {"refs/heads/master", "refs/heads/low"});
		var view = window.history.paned.commit_list_view;
		var column = window.history.paned.column_subject;

		collapse_item(window, long_subject, "Collapse 1 commit");

		var row = row_of(window, long_subject);
		var surface = drawn(view);
		var end = ink_end(window, column, row);
		var subject = 3 * 255;
		var tail = 3 * 255;
		Gdk.Rectangle area;
		int x;
		int y;

		view.get_background_area(new Gtk.TreePath.from_indices(row), column, out area);
		view.convert_bin_window_to_widget_coords(area.x, area.y, out x, out y);

		for (var j = y; j < y + area.height; j++)
		{
			for (var i = x + end - 70; i <= x + end - 35; i++)
			{
				subject = int.min(subject, ink_of(pixel_at(surface, i, j)));
			}

			for (var i = x + end - 8; i <= x + end; i++)
			{
				tail = int.min(tail, ink_of(pixel_at(surface, i, j)));
			}
		}

		assert_cmpint(end, CompareOperator.GT, area.width - 40);
		assert_cmpint(tail, CompareOperator.GT, subject);

		state.reset("size");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_column_dragged_by_its_title_keeps_its_place()
{
	try
	{
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.history");
		var repo = Repo.create();

		repo.commit("first");
		settings.reset("column-order");

		var window = opened(repo, {"refs/heads/master"});
		var titles = window.history.paned.titles;

		settle(400);
		drag_title(titles.get_column(1), titles.get_column(0));

		assert_cmpstr(column_titles(window), CompareOperator.EQ, "Lines,Subject,Hash,Author,Date");

		window.destroy();
		window = opened(repo, {"refs/heads/master"});
		settle(400);

		assert_cmpstr(column_titles(window), CompareOperator.EQ, "Lines,Subject,Hash,Author,Date");

		settings.reset("column-order");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_column_edge_pushes_the_columns_after_it_past_the_list_edge()
{
	try
	{
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.history");
		var sizes = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.window");
		var repo = Repo.create();

		repo.commit("first");
		settings.reset("column-widths");
		sizes.set_value("size", new Variant("(ii)", 1180, 600));

		var window = opened(repo, {"refs/heads/master"});
		var paned = window.history.paned;

		settle(400);

		var lines = paned.column_lines.width;
		var hash = paned.column_hash.width;
		var author = paned.column_author.width;

		drag_edge(window, 1, 400);

		assert_cmpint(paned.column_lines.width, CompareOperator.EQ, lines + 400);
		assert_cmpint(paned.column_hash.width, CompareOperator.EQ, hash);
		assert_cmpint(paned.column_author.width, CompareOperator.EQ, author);
		assert_true(scrolls_sideways(window));

		settings.reset("column-widths");
		sizes.reset("size");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_column_edge_slides_the_columns_after_it()
{
	try
	{
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.history");
		var sizes = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.window");
		var repo = Repo.create();

		repo.commit("first");
		settings.reset("column-widths");
		sizes.set_value("size", new Variant("(ii)", 1180, 600));

		var window = opened(repo, {"refs/heads/master"});
		var paned = window.history.paned;

		settle(400);

		var subject = paned.column_subject.width;
		var hash = paned.column_hash.width;
		var author = paned.column_author.width;
		var start = paned.column_author.x_offset;

		drag_edge(window, 2, 30);

		assert_cmpint(paned.column_hash.width, CompareOperator.EQ, hash + 30);
		assert_cmpint(paned.column_author.width, CompareOperator.EQ, author);
		assert_cmpint(paned.column_author.x_offset, CompareOperator.EQ, start + 30);
		assert_cmpint(paned.column_subject.width, CompareOperator.EQ, subject);
		assert_last_column_fills(window);

		settings.reset("column-widths");
		sizes.reset("size");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_column_narrowed_to_its_title_pulls_the_columns_after_it_back()
{
	try
	{
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.history");
		var sizes = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.window");
		var repo = Repo.create();

		repo.commit("first");
		settings.reset("column-widths");
		sizes.set_value("size", new Variant("(ii)", 1180, 600));

		var window = opened(repo, {"refs/heads/master"});
		var paned = window.history.paned;

		settle(400);

		var subject = paned.column_subject.width;
		var lines = paned.column_lines.width;
		var hash = paned.column_hash.width;
		var start = paned.column_hash.x_offset;

		drag_edge(window, 1, -lines);

		var by = lines - paned.column_lines.min_width;

		assert_cmpint(paned.column_subject.width, CompareOperator.EQ, subject);
		assert_cmpint(paned.column_lines.width, CompareOperator.EQ, paned.column_lines.min_width);
		assert_cmpint(paned.column_hash.width, CompareOperator.EQ, hash);
		assert_cmpint(paned.column_hash.x_offset, CompareOperator.EQ, start - by);
		assert_last_column_fills(window);

		settings.reset("column-widths");
		sizes.reset("size");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_column_narrowed_by_its_title_stays_as_wide_as_its_title()
{
	try
	{
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.history");
		var repo = Repo.create();

		repo.commit("first");
		settings.reset("column-widths");

		var window = opened(repo, {"refs/heads/master"});
		var subject = window.history.paned.titles.get_column(0).get_button();
		int least;
		int title;

		settle(400);
		subject.get_preferred_width(out least, out title);
		drag_subject_edge(window, -subject.get_allocated_width());

		assert_cmpint(window.history.paned.column_subject.width, CompareOperator.EQ, title);
		assert_titles_in_line(window);

		settings.reset("column-widths");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_column_unticked_in_the_title_menu_stays_hidden()
{
	try
	{
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.history");
		var repo = Repo.create();

		repo.commit("first");
		settings.reset("hidden-columns");

		var window = opened(repo, {"refs/heads/master"});
		var titles = window.history.paned.titles;

		settle(400);
		click_widget(titles.get_column(0).get_button(), Gdk.BUTTON_SECONDARY);
		settle(300);

		assert_cmpstr(menu_labels(), CompareOperator.EQ, "Subject,Lines,Hash,Author,Date");

		var item = menu_item("Hash");

		item.activate();
		((Gtk.Menu)item.get_parent()).popdown();
		settle(300);

		assert_false(window.history.paned.column_hash.visible);
		assert_false(titles.get_column(2).visible);

		window.destroy();
		window = opened(repo, {"refs/heads/master"});
		settle(400);

		assert_false(window.history.paned.column_hash.visible);
		assert_false(window.history.paned.titles.get_column(2).visible);

		settings.reset("hidden-columns");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_column_widened_by_its_title_keeps_its_width()
{
	try
	{
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.history");
		var repo = Repo.create();

		repo.commit("first");
		settings.reset("column-widths");

		var window = opened(repo, {"refs/heads/master"});
		var hash = window.history.paned.titles.get_column(2);

		settle(400);

		var width = hash.width;

		drag_edge(window, 2, 50);

		assert_cmpint(window.history.paned.column_hash.width, CompareOperator.EQ, width + 50);

		window.destroy();
		window = opened(repo, {"refs/heads/master"});
		settle(400);

		assert_cmpint(window.history.paned.column_hash.width, CompareOperator.EQ, width + 50);

		settings.reset("column-widths");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_crossing_line_keeps_2_px_clear_of_the_letters()
{
	try
	{
		var repo = crossed_repo();
		var window = crossed_window(repo);
		var box = row_box(window, row_of(window, "mmmmmmmmmmmm"));
		var hex = line_hex(window, "side one");
		var surface = drawn(window.history.paned.commit_list_view);
		var left = line_left(surface, box, hex);
		var lit = 0;
		var broken = 0;

		assert_cmpint(left, CompareOperator.GE, 0);

		for (var j = box.y; j < box.y + box.height; j++)
		{
			for (var i = left; i <= left + 1; i++)
			{
				if ("%06x".printf(*(uint32*)pixel_at(surface, i, j) & 0xffffff) != hex)
				{
					broken++;
					continue;
				}

				lit++;

				for (var dj = -2; dj <= 2; dj++)
				{
					for (var di = -2; di <= 2; di++)
					{
						assert_false(is_ink(pixel_at(surface, i + di, j + dj)));
					}
				}
			}
		}

		assert_cmpint(lit, CompareOperator.GT, 0);
		assert_cmpint(broken, CompareOperator.GT, 0);

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_crossing_line_shows_between_stacked_labels()
{
	try
	{
		var repo = Repo.create();
		repo.commit("first");
		repo.commit("one");
		repo.branch("feature-one-long-name");
		repo.commit("two");
		repo.branch("feature-two-long-name");
		repo.git({"checkout", "--quiet", "-b", "side", "master~2"});
		repo.commit("side one", "side");
		repo.checkout("master");
		repo.commit("main three");

		var window = opened(repo, {"refs/heads/master", "refs/heads/side", "refs/heads/feature-one-long-name", "refs/heads/feature-two-long-name"});

		assert_cmpstr(subjects_of(window), CompareOperator.EQ, "main three,side one,two,one,first");
		assert_cmpuint(lane_of(window, "side one"), CompareOperator.EQ, 1);

		var row = row_of(window, "two");
		var upper = row_box(window, row);
		var lower = row_box(window, row_of(window, "one"));
		var lanes = window.history.paned.renderer_subject;
		var x = upper.x + (int)lanes.lane_centre(window.history.rows()[row], 1);
		var hex = line_hex(window, "side one");
		var surface = drawn(window.history.paned.commit_list_view);
		int first;
		int last;
		var lit = 0;

		label_span(window, row, "feature-two-long-name", out first, out last);

		assert_cmpint(upper.x + first, CompareOperator.LT, x);
		assert_cmpint(upper.x + last, CompareOperator.GT, x);

		for (var j = upper.y + upper.height - 2; j < lower.y + 2; j++)
		{
			for (var i = x - 1; i <= x + 1; i++)
			{
				if ("%06x".printf(*(uint32*)pixel_at(surface, i, j) & 0xffffff) == hex)
				{
					lit++;
				}
			}
		}

		assert_cmpint(lit, CompareOperator.GT, 0);

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_double_click_on_a_border_fits_the_column_to_its_left()
{
	try
	{
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID
		                            + ".state.history");
		var sizes = new Settings(Gitrlf.Config.APPLICATION_ID
		                         + ".state.window");
		var repo = Repo.create();

		repo.git({"-c", "user.name=Wolfgang Amadeus Mozart von Salzburg",
		          "commit", "--quiet", "--allow-empty", "-m", "oldest"});

		for (var i = 0; i < 40; i++)
		{
			repo.commit("change %d".printf(i));
		}

		settings.reset("column-widths");
		sizes.set_value("size", new Variant("(ii)", 1180, 600));

		var window = opened(repo, {"refs/heads/master"});
		var paned = window.history.paned;
		var widest = 0;

		settle(400);

		var hash = paned.column_hash.width;
		var start = paned.column_author.x_offset;

		double_click_edge(window, 3);

		for (var row = 0; row <= 40; row++)
		{
			widest = int.max(widest, entry_width(window, paned.column_author, row));
		}

		assert_cmpint(paned.column_author.width, CompareOperator.EQ, widest);
		assert_cmpint(paned.column_author.x_offset, CompareOperator.EQ, start);
		assert_cmpint(paned.column_hash.width, CompareOperator.EQ, hash);
		assert_cmpint(paned.column_date.x_offset, CompareOperator.EQ,
		              start + widest);
		assert_last_column_fills(window);
		assert_titles_in_line(window);

		settings.reset("column-widths");
		sizes.reset("size");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_double_click_on_a_border_shows_the_whole_text_under_a_theme_that_pads_cells()
{
	try
	{
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID
		                            + ".state.history");
		var sizes = new Settings(Gitrlf.Config.APPLICATION_ID
		                         + ".state.window");
		var theme = new Gtk.CssProvider();
		var screen = Gdk.Screen.get_default();
		var repo = Repo.create();

		theme.load_from_data(".cell { padding: 0 4px; }");
		Gtk.StyleContext.add_provider_for_screen(screen, theme, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION);
		repo.commit("first");
		repo.commit("second");
		settings.reset("column-widths");
		sizes.set_value("size", new Variant("(ii)", 1180, 600));

		var window = opened(repo, {"refs/heads/master"});
		var paned = window.history.paned;

		settle(400);
		drag_edge(window, 2, 40);

		var wide = paned.column_hash.width;
		var whole = ink_end(window, paned.column_hash, 1);

		double_click_edge(window, 2);

		assert_cmpint(paned.column_hash.width, CompareOperator.LT, wide);
		assert_cmpint(ink_end(window, paned.column_hash, 1), CompareOperator.EQ, whole);

		settings.reset("column-widths");
		sizes.reset("size");
		window.destroy();
		repo.remove();
		Gtk.StyleContext.remove_provider_for_screen(screen, theme);
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_double_click_on_a_title_edge_keeps_the_titles_in_line()
{
	try
	{
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.history");
		var repo = Repo.create();

		repo.commit("first");
		settings.reset("column-widths");

		var window = opened(repo, {"refs/heads/master"});

		settle(400);
		double_click_edge(window, 0);

		assert_titles_in_line(window);

		settings.reset("column-widths");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_double_click_on_the_border_after_lines_gives_back_its_opening_width()
{
	try
	{
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID
		                            + ".state.history");
		var sizes = new Settings(Gitrlf.Config.APPLICATION_ID
		                         + ".state.window");
		var repo = Repo.create();

		repo.commit("first");
		settings.reset("column-widths");
		sizes.set_value("size", new Variant("(ii)", 1180, 600));

		var window = opened(repo, {"refs/heads/master"});
		var paned = window.history.paned;

		settle(400);

		var opening = paned.column_lines.width;
		var hash = paned.column_hash.x_offset;

		drag_edge(window, 1, 40);
		double_click_edge(window, 1);

		assert_cmpint(paned.column_lines.width, CompareOperator.EQ, opening);
		assert_cmpint(paned.column_hash.x_offset, CompareOperator.EQ, hash);

		settings.reset("column-widths");
		sizes.reset("size");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_dragged_sidebar_keeps_its_width()
{
	try
	{
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.history");
		var repo = Repo.create();

		repo.commit("first");
		settings.reset("paned-sidebar-dragged");
		settings.reset("paned-sidebar-position");

		var window = opened(repo, {"refs/heads/master"});
		var paned = window.history.paned.paned_sidebar;
		int x;
		int y;
		int width;
		int height;

		settle(400);

		var fitted = paned.position;

		paned.get_handle_window().get_origin(out x, out y);
		paned.get_handle_window().get_geometry(null, null, out width, out height);
		drag(x + width / 2, y + height / 2, x + width / 2 + 60, y + height / 2);
		settle(400);

		assert_cmpint(paned.position, CompareOperator.EQ, fitted + 60);
		assert_true(settings.get_boolean("paned-sidebar-dragged"));
		assert_cmpint(settings.get_int("paned-sidebar-position"), CompareOperator.EQ, fitted + 60);

		window.destroy();
		window = opened(repo, {"refs/heads/master"});
		settle(400);

		assert_cmpint(window.history.paned.paned_sidebar.position, CompareOperator.EQ, fitted + 60);

		settings.reset("paned-sidebar-dragged");
		settings.reset("paned-sidebar-position");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_group_with_no_tick_opens_folded()
{
	try
	{
		var repo = Repo.create();
		repo.branched();

		var window = opened(repo, {"refs/heads/master", "refs/heads/feature/scan"});

		assert_cmpstr(folded(window), CompareOperator.EQ, "local:fix|section:remotes|remote:origin|section:tags");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_hidden_line_is_kept_when_the_repository_opens_again()
{
	try
	{
		var state = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.history");
		var repo = Repo.create();
		repo.stacked();

		var location = Gitrlf.Application.discover_repository(repo.path);
		var window = new Gitrlf.Window(application());
		window.open_repository(location, null, {}, repo.path);
		window.show();
		drain();

		hide_line(window, "tools");
		window.destroy();

		window = new Gitrlf.Window(application());
		window.open_repository(location, null, {}, repo.path);
		window.show();
		drain();

		var note = window.history.paned.hidden_note;

		assert_cmpstr(ticked_names(window), CompareOperator.EQ, "refs/heads/master");
		assert_true(note.visible);
		assert_cmpstr(note.get_text(), CompareOperator.EQ, "1 line hidden. Show");

		note.activate_link("show");
		drain();

		assert_cmpstr(ticked_names(window), CompareOperator.EQ, "refs/heads/master,refs/heads/pipeline,refs/heads/readme,refs/heads/solver,refs/heads/tools");

		state.reset("ticks");
		state.reset("hidden-lines");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_line_names_the_local_branches_at_or_above_the_pointer()
{
	try
	{
		var repo = Repo.create();
		repo.commit("first");
		repo.git({"checkout", "--quiet", "-b", "feature"});
		repo.commit("second", "feature");
		repo.git({"update-ref", "refs/remotes/origin/feature", "HEAD"});
		repo.commit("third", "feature");

		var window = opened(repo, {"refs/heads/master", "refs/heads/feature", "refs/remotes/origin/feature"});

		assert_cmpstr(subjects_of(window), CompareOperator.EQ, "third,second,first");
		assert_cmpstr(line_tip(window, 1, 0, 0.1), CompareOperator.EQ, "feature");
		assert_cmpstr(line_tip(window, 1, 0, 0.9), CompareOperator.EQ, "feature");
		assert_cmpstr(line_tip(window, 2, 0, 0.5), CompareOperator.EQ, "feature\nmaster");
		assert_null(line_tip(window, 1, 4, 0.5));

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_label_starts_after_the_lane_of_its_commit()
{
	try
	{
		var repo = crossed_repo();
		var window = crossed_window(repo);
		var row = row_of(window, "main two");
		var box = row_box(window, row);
		var below = row_box(window, row_of(window, "mmmmmmmmmmmm"));
		var left = line_left(drawn(window.history.paned.commit_list_view), below, line_hex(window, "side one"));
		int first;
		int last;

		label_span(window, row, "alpha", out first, out last);

		assert_cmpint(left, CompareOperator.GE, 0);
		assert_cmpint(box.x + first, CompareOperator.LT, left);
		assert_cmpint(box.x + last, CompareOperator.GT, left);

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_line_names_a_branch_whose_tip_the_search_hides()
{
	try
	{
		var repo = Repo.create();
		repo.commit("first");
		repo.git({"checkout", "--quiet", "-b", "feature"});
		repo.commit("lexer one", "feature");
		repo.commit("lexer two", "feature");
		repo.commit("docs", "feature");
		repo.checkout("master");

		var window = opened(repo, {"refs/heads/master", "refs/heads/feature"});

		window.history.search_visible = true;
		window.history.search_field.text = "lexer";
		window.history.search_field.activate();
		settle(400);
		window.history.only_matches = true;
		settle(200);

		assert_cmpstr(subjects_of(window), CompareOperator.EQ, "lexer two,lexer one");
		assert_cmpstr(line_tip(window, 0, 0, 0.5), CompareOperator.EQ, "feature");
		assert_cmpstr(line_tip(window, 1, 0, 0.1), CompareOperator.EQ, "feature");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_line_names_a_remote_branch_with_no_local_branch()
{
	try
	{
		var repo = Repo.create();
		repo.commit("first");
		repo.git({"checkout", "--quiet", "-b", "fix"});
		repo.commit("fix one", "fix");
		repo.git({"update-ref", "refs/remotes/origin/fix", "HEAD"});
		repo.checkout("master");
		repo.delete_branch("fix");

		var window = opened(repo, {"refs/heads/master", "refs/remotes/origin/fix"});

		assert_cmpstr(subjects_of(window), CompareOperator.EQ, "fix one,first");
		assert_cmpuint(lane_of(window, "fix one"), CompareOperator.EQ, 1);
		assert_cmpstr(line_tip(window, 0, 1, 0.5), CompareOperator.EQ, "origin/fix");
		assert_cmpstr(line_tip(window, 1, 0, 0.5), CompareOperator.EQ, "master");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_line_that_crosses_no_subject_sits_one_lane_from_its_neighbour()
{
	try
	{
		var repo = Repo.create();
		repo.commit("first");
		repo.commit("main two");
		repo.git({"checkout", "--quiet", "-b", "side"});
		repo.commit("side one", "side");
		repo.checkout("master");
		repo.commit("main three");

		var window = opened(repo, {"refs/heads/master", "refs/heads/side"});

		assert_cmpstr(subjects_of(window), CompareOperator.EQ, "main three,side one,main two,first");
		assert_cmpuint(lane_of(window, "side one"), CompareOperator.EQ, 1);

		var box = row_box(window, row_of(window, "side one"));
		var middle = Gdk.Rectangle() { x = box.x, y = box.y + box.height / 2, width = box.width, height = 1 };
		var surface = drawn(window.history.paned.commit_list_view);
		var ground = *(uint32*)pixel_at(surface, middle.x, middle.y);
		var main = middle.x;
		var side = line_left(surface, middle, line_hex(window, "side one"));

		while (*(uint32*)pixel_at(surface, main, middle.y) == ground)
		{
			main++;
		}

		assert_cmpint(side, CompareOperator.GE, 0);
		assert_cmpint(side - main, CompareOperator.LT, (int)window.history.paned.renderer_subject.lane_width);

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_line_with_no_branch_above_it_names_none()
{
	try
	{
		var repo = Repo.create();
		repo.commit("first");
		repo.git({"checkout", "--quiet", "-b", "side"});
		repo.commit("side one", "side");
		repo.checkout("master");
		repo.commit("main two");
		repo.merge("side");
		repo.delete_branch("side");

		var window = opened(repo, {"refs/heads/master"});

		assert_cmpstr(subjects_of(window), CompareOperator.EQ, "Merge branch 'side',main two,side one,first");
		assert_cmpuint(lane_of(window, "side one"), CompareOperator.EQ, 1);
		assert_cmpstr(line_tip(window, 2, 0, 0.5), CompareOperator.EQ, "master");
		assert_null(line_tip(window, 2, 1, 0.5));

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_ref_ticked_by_hand_leaves_its_hidden_line()
{
	try
	{
		var repo = Repo.create();
		repo.stacked();

		var window = opened(repo, {"refs/heads/master", "refs/heads/pipeline", "refs/heads/readme", "refs/heads/solver", "refs/heads/tools"});
		var note = window.history.paned.hidden_note;

		hide_line(window, "tools");
		check_of(window, "readme").clicked();
		drain();

		assert_true(note.visible);

		foreach (var name in new string[] { "pipeline", "solver", "tools" })
		{
			check_of(window, name).clicked();
		}

		drain();

		assert_false(note.visible);

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_reopened_repository_ends_the_date_at_the_list_edge()
{
	try
	{
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.history");
		var sizes = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.window");
		var repo = Repo.create();

		repo.commit("first");
		settings.reset("column-widths");
		sizes.set_value("size", new Variant("(ii)", 1180, 600));

		var window = opened(repo, {"refs/heads/master"});
		var paned = window.history.paned;

		settle(400);

		var author = paned.column_author.width;

		window.destroy();
		sizes.set_value("size", new Variant("(ii)", 1300, 600));
		window = opened(repo, {"refs/heads/master"});
		paned = window.history.paned;
		settle(400);

		var date = paned.column_date;

		assert_cmpint(paned.column_author.width, CompareOperator.EQ, author);
		assert_cmpint(date.width, CompareOperator.EQ, date.fixed_width);
		assert_cmpint(date.x_offset + date.width, CompareOperator.EQ,
		              paned.commit_list_view.get_allocated_width());

		settings.reset("column-widths");
		sizes.reset("size");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_reopened_repository_keeps_the_widths_set_by_hand()
{
	try
	{
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.history");
		var sizes = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.window");
		var repo = Repo.create();

		repo.commit("first");
		settings.reset("column-widths");
		sizes.set_value("size", new Variant("(ii)", 1180, 600));

		var window = opened(repo, {"refs/heads/master"});
		var paned = window.history.paned;

		settle(400);
		drag_edge(window, 2, 30);

		var subject = paned.column_subject.width;
		var hash = paned.column_hash.width;

		window.destroy();
		sizes.set_value("size", new Variant("(ii)", 1300, 600));
		window = opened(repo, {"refs/heads/master"});
		paned = window.history.paned;
		settle(400);

		assert_cmpint(paned.column_subject.width, CompareOperator.EQ, subject);
		assert_cmpint(paned.column_hash.width, CompareOperator.EQ, hash);
		assert_last_column_fills(window);

		settings.reset("column-widths");
		sizes.reset("size");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_repository_opened_for_the_first_time_fits_its_columns_to_the_list()
{
	try
	{
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.history");
		var sizes = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.window");
		var first = Repo.create();
		var second = Repo.create();

		first.commit("first");
		second.commit("first");
		settings.reset("column-widths");
		sizes.set_value("size", new Variant("(ii)", 1180, 600));

		var window = opened(first, {"refs/heads/master"});

		settle(400);

		var subject = window.history.paned.column_subject.width;

		drag_subject_edge(window, -100);

		assert_cmpint(window.history.paned.column_subject.width, CompareOperator.LT, subject);

		window.destroy();
		window = opened(second, {"refs/heads/master"});
		settle(400);

		assert_cmpint(window.history.paned.column_subject.width, CompareOperator.EQ, subject);
		assert_false(scrolls_sideways(window));
		assert_last_column_fills(window);

		settings.reset("column-widths");
		sizes.reset("size");
		window.destroy();
		first.remove();
		second.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_repository_opened_in_a_narrow_window_gives_the_subject_its_title_width()
{
	try
	{
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.history");
		var sizes = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.window");
		var repo = Repo.create();

		repo.commit("first");
		settings.reset("column-widths");
		sizes.set_value("size", new Variant("(ii)", 650, 500));

		var window = opened(repo, {"refs/heads/master"});
		var subject = window.history.paned.titles.get_column(0).get_button();
		int least;
		int title;

		settle(400);
		subject.get_preferred_width(out least, out title);

		assert_true(scrolls_sideways(window));
		assert_cmpint(window.history.paned.column_subject.width, CompareOperator.EQ, title);

		settings.reset("column-widths");
		sizes.reset("size");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_row_is_lit_only_once_the_user_picks_it()
{
	try
	{
		var repo = Repo.create();
		commit_two_files(repo, "first");
		commit_two_files(repo, "second");
		commit_two_files(repo, "third");

		var window = opened(repo, {"refs/heads/master"});
		var view = window.history.paned.commit_list_view;

		point_at(0, 0);
		settle(300);

		assert_cmpstr(lit_rows(window), CompareOperator.EQ, "");

		click_row(window, 1);

		assert_false(details_shown(window));
		assert_cmpstr(lit_rows(window), CompareOperator.EQ, "second");

		click_row(window, 1, 2);

		assert_true(details_shown(window));
		assert_cmpstr(lit_rows(window), CompareOperator.EQ, "second");

		click_row(window, 1, 2);

		assert_false(details_shown(window));
		assert_cmpstr(lit_rows(window), CompareOperator.EQ, "second");

		view.grab_focus();
		Gtk.test_widget_send_key(view, Gdk.Key.Down, 0);
		settle(100);

		assert_false(details_shown(window));
		assert_cmpstr(lit_rows(window), CompareOperator.EQ, "first");

		window.history.paned.details_visible = true;
		settle(100);
		window.history.escape();
		settle(100);

		assert_cmpstr(lit_rows(window), CompareOperator.EQ, "first");

		window.history.jump("refs/heads/master");
		settle(100);

		assert_false(details_shown(window));
		assert_cmpstr(lit_rows(window), CompareOperator.EQ, "third");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_row_is_plain_until_picked_under_a_theme_that_paints_the_selection()
{
	try
	{
		var theme = new Gtk.CssProvider();
		var screen = Gdk.Screen.get_default();

		theme.load_from_data(".cell:selected { background-image: linear-gradient(#ff0000, #ff0000); }");
		Gtk.StyleContext.add_provider_for_screen(screen, theme, Gtk.STYLE_PROVIDER_PRIORITY_THEME);

		var repo = Repo.create();
		commit_two_files(repo, "first");
		commit_two_files(repo, "second");

		var window = opened(repo, {"refs/heads/master"});

		point_at(0, 0);
		settle(300);

		assert_cmpstr(lit_rows(window), CompareOperator.EQ, "");

		var middle = label_x(window, 0, "master");
		var unlit = row_strip(window, 0, middle - 8, middle + 8);

		click_row(window, 1);

		assert_cmpstr(lit_rows(window), CompareOperator.EQ, "first");
		assert_cmpstr(row_strip(window, 0, middle - 8, middle + 8), CompareOperator.EQ, unlit);

		window.destroy();
		repo.remove();
		Gtk.StyleContext.remove_provider_for_screen(screen, theme);
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_subject_starts_after_the_lane_of_its_commit()
{
	try
	{
		var repo = crossed_repo();
		var window = crossed_window(repo);
		var box = row_box(window, row_of(window, "W W W"));
		var surface = drawn(window.history.paned.commit_list_view);
		var left = line_left(surface, box, line_hex(window, "side one"));
		var lane = (int)window.history.paned.renderer_subject.lane_width;
		var first = -1;
		var last = -1;

		for (var i = box.x + lane; i < left; i++)
		{
			var inked = false;

			for (var j = box.y; j < box.y + box.height; j++)
			{
				inked = inked || is_ink(pixel_at(surface, i, j));
			}

			if (inked && (first < 0 || last == i - 1))
			{
				first = first < 0 ? i : first;
				last = i;
			}
		}

		assert_cmpint(first, CompareOperator.GE, 0);
		assert_cmpint(last + 3, CompareOperator.LE, left);

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_wider_sidebar_keeps_every_column_width()
{
	try
	{
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.history");
		var sizes = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.window");
		var repo = Repo.create();

		repo.commit("first");
		settings.reset("column-widths");
		settings.reset("paned-sidebar-dragged");
		settings.reset("paned-sidebar-position");
		sizes.set_value("size", new Variant("(ii)", 1180, 600));

		var window = opened(repo, {"refs/heads/master"});
		var paned = window.history.paned.paned_sidebar;
		int x;
		int y;
		int width;
		int height;

		settle(400);

		var subject = window.history.paned.column_subject.width;

		paned.get_handle_window().get_origin(out x, out y);
		paned.get_handle_window().get_geometry(null, null, out width, out height);
		drag(x + width / 2, y + height / 2, x + width / 2 + 200, y + height / 2);
		settle(400);

		assert_cmpint(window.history.paned.column_subject.width, CompareOperator.EQ, subject);
		assert_true(scrolls_sideways(window));

		settings.reset("column-widths");
		settings.reset("paned-sidebar-dragged");
		settings.reset("paned-sidebar-position");
		sizes.reset("size");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_window_change_goes_to_the_last_column_alone()
{
	try
	{
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.history");
		var sizes = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.window");
		var repo = Repo.create();

		repo.commit("first");
		settings.reset("column-widths");
		sizes.set_value("size", new Variant("(ii)", 1180, 600));

		var window = opened(repo, {"refs/heads/master"});
		var paned = window.history.paned;

		settle(400);

		var view = paned.commit_list_view;
		var list = view.get_allocated_width();
		var subject = paned.column_subject.width;
		var date = paned.column_date.width;

		window.resize(1300, 600);
		settle(400);

		var change = view.get_allocated_width() - list;

		assert_cmpint(change, CompareOperator.GT, 0);
		assert_cmpint(paned.column_subject.width, CompareOperator.EQ, subject);
		assert_cmpint(paned.column_date.width, CompareOperator.EQ, date + change);
		assert_false(scrolls_sideways(window));

		settings.reset("column-widths");
		sizes.reset("size");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_back_arrow_steps_back_from_the_full_diff()
{
	try
	{
		var repo = two_files();
		var window = opened(repo, {"refs/heads/master"});
		Gtk.Button? back = null;

		foreach (var widget in find_all(window, typeof(Gtk.Button)))
		{
			if (((Gtk.Button)widget).action_name == "win.dash")
			{
				back = (Gtk.Button)widget;
			}
		}

		var tooltip = back.tooltip_text;

		click_row(window, 0, 2);
		click_widget(label_with(window.history.diff_view, "b"));
		settle(300);

		assert_true(only_details_shown(window));
		assert_cmpstr(back.tooltip_text, CompareOperator.EQ, "Show the refs and the list");

		window.activate_action("dash", null);
		settle(100);

		assert_true(details_shown(window));
		assert_true(window.history.paned.commit_list_view.get_mapped());
		assert_nonnull(window.repository);
		assert_cmpstr(back.tooltip_text, CompareOperator.EQ, tooltip);

		window.activate_action("dash", null);
		settle(100);

		assert_null(window.repository);

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_bottom_pane_is_hidden_at_the_start()
{
	try
	{
		var repo = Repo.create();
		repo.commit("first");

		var window = opened(repo, {"refs/heads/master"});
		var panels = window.history.paned.paned_panels;

		assert_false(details_shown(window));
		assert_cmpint(panels.get_allocated_height(), CompareOperator.GT, 300);
		assert_cmpint(window.history.paned.stack_list.get_allocated_height(), CompareOperator.GE, panels.get_allocated_height() - 2);

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_bottom_pane_spans_the_refs_panel_and_the_list()
{
	try
	{
		var repo = two_files();

		var window = opened(repo, {"refs/heads/master"});
		var view = window.history.paned.commit_list_view;
		var refs = window.history.paned.refs_list.get_ancestor(typeof(Gtk.ScrolledWindow));
		var list = window.history.paned.stack_list;
		var pane = window.history.paned.box_details;

		view.grab_focus();
		Gtk.test_widget_send_key(view, Gdk.Key.Return, 0);
		settle(100);

		assert_true(details_shown(window));

		int refs_x;
		int refs_y;
		int list_x;
		int list_y;
		int pane_x;
		int pane_y;
		refs.translate_coordinates(window, 0, 0, out refs_x, out refs_y);
		list.translate_coordinates(window, 0, 0, out list_x, out list_y);
		pane.translate_coordinates(window, 0, 0, out pane_x, out pane_y);

		assert_cmpint(pane_x, CompareOperator.EQ, refs_x);
		assert_cmpint(pane_x + pane.get_allocated_width(), CompareOperator.EQ, list_x + list.get_allocated_width());
		assert_cmpint(pane_y, CompareOperator.GE, refs_y + refs.get_allocated_height());
		assert_cmpint(pane_y, CompareOperator.GE, list_y + list.get_allocated_height());

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_bytes_that_are_not_utf8_show_as_replacements()
{
	try
	{
		var repo = Repo.create();
		repo.commit("first");

		var message = repo.path.get_parent().get_child(repo.path.get_basename() + "-message");
		message.replace_contents("caf\xe9 au lait\n".data, null, false, FileCreateFlags.NONE, null);
		repo.git({"-c", "user.name=Fran\xe7ois", "commit", "--quiet", "--allow-empty", "-F", message.get_path()});

		var window = opened(repo, {"refs/heads/master"});
		var model = window.history.paned.commit_list_view.model;
		Gtk.TreeIter iter;

		assert_true(model.get_iter_first(out iter));

		Value subject;
		Value author;
		model.get_value(iter, Gitg.CommitModelColumns.SUBJECT, out subject);
		model.get_value(iter, Gitg.CommitModelColumns.AUTHOR_NAME, out author);

		assert_true(subject.get_string().validate());
		assert_true(author.get_string().validate());
		assert_true(subject.get_string().has_prefix("caf"));
		assert_true(subject.get_string().has_suffix(" au lait"));

		window.destroy();
		message.delete();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_changes_rows_colour_their_lines_until_picked()
{
	try
	{
		var repo = changes_repo();
		var window = opened(repo, {"refs/heads/master"});
		var paned = window.history.paned;
		var view = paned.commit_list_view;
		Gtk.TreeIter iter;

		assert_true(view.model.get_iter_first(out iter));
		lines_text(view, iter);
		view.scroll_to_cell(view.model.get_path(iter), view.get_column(1),
		                    false, 0, 0);
		settle(300);

		assert_cmpstr(lines_tint(window, paned.staged_row, 0),
		              CompareOperator.EQ, "green");
		assert_cmpstr(lines_tint(window, paned.staged_row, 1),
		              CompareOperator.EQ, "red");

		paned.changes.select_row(paned.staged_row);
		settle(300);

		assert_cmpstr(lines_tint(window, paned.staged_row, 0),
		              CompareOperator.EQ, "green 0, red 0");
		assert_cmpstr(lines_tint(window, paned.staged_row, 1),
		              CompareOperator.EQ, "green 0, red 0");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_changes_rows_hide_a_count_with_no_room_in_the_lines_column()
{
	try
	{
		var repo = changes_repo();
		var window = opened(repo, {"refs/heads/master"});
		var paned = window.history.paned;
		var lines = paned.column_lines;

		settle(300);

		assert_true(paned.unstaged_removed.get_mapped());

		lines.min_width = -1;
		lines.fixed_width = lines.get_cells().data.width;
		settle(300);

		assert_true(paned.unstaged_added.get_mapped());
		assert_false(paned.unstaged_removed.get_mapped());

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_changes_rows_hide_the_parts_of_hidden_columns()
{
	try
	{
		var repo = changes_repo();
		var window = opened(repo, {"refs/heads/master"});
		var paned = window.history.paned;
		var label = label_with(paned.unstaged_row, "Unstaged changes");

		settle(300);

		assert_true(paned.unstaged_added.get_mapped());
		assert_true(label.get_mapped());

		paned.column_lines.visible = false;
		paned.column_subject.visible = false;
		settle(300);

		assert_false(paned.unstaged_added.get_mapped());
		assert_false(paned.unstaged_removed.get_mapped());
		assert_false(label.get_mapped());

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_changes_rows_set_their_label_in_the_subject_column()
{
	try
	{
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.history");
		var repo = changes_repo();

		settings.reset("column-order");
		settings.reset("column-widths");

		var window = opened(repo, {"refs/heads/master"});
		var paned = window.history.paned;
		var titles = paned.titles;
		var subject = titles.get_column(0);

		titles.move_column_after(titles.get_column(1), null);
		settle(300);

		assert_label_in_subject(window);

		subject.expand = false;
		subject.fixed_width = 60;
		settle(300);

		assert_label_in_subject(window);

		settings.reset("column-order");
		settings.reset("column-widths");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_changes_rows_set_their_lines_under_the_lines_column()
{
	try
	{
		var sizes = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.window");
		var repo = changes_repo();
		var window = opened(repo, {"refs/heads/master"});
		var paned = window.history.paned;
		var view = paned.commit_list_view;
		Gtk.TreeIter iter;

		assert_true(view.model.get_iter_first(out iter));
		assert_cmpstr(lines_text(view, iter), CompareOperator.EQ, "+1,-1");

		view.scroll_to_cell(view.model.get_path(iter), view.get_column(1),
		                    false, 0, 0);
		settle(300);

		var below = lines_ink(window, null);

		assert_false("none" in below);
		assert_cmpstr(lines_ink(window, paned.staged_row), CompareOperator.EQ,
		              below);

		drag_subject_edge(window, 40);
		settle(500);

		assert_cmpstr(lines_ink(window, null), CompareOperator.NE, below);
		assert_cmpstr(lines_ink(window, paned.staged_row), CompareOperator.EQ,
		              lines_ink(window, null));

		sizes.reset("size");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_changes_rows_show_their_added_and_removed_lines()
{
	try
	{
		var repo = changes_repo();
		var window = opened(repo, {"refs/heads/master"});
		var paned = window.history.paned;

		assert_cmpstr(paned.staged_added.get_text(), CompareOperator.EQ, "+1");
		assert_cmpstr(paned.staged_removed.get_text(), CompareOperator.EQ,
		              "-1");
		assert_cmpstr(paned.unstaged_added.get_text(), CompareOperator.EQ,
		              "+0");
		assert_cmpstr(paned.unstaged_removed.get_text(), CompareOperator.EQ,
		              "-0");

		FileUtils.set_contents(repo.path.get_child("notes").get_path(),
		                       "c\nd\ne\nf\n");
		window.history.read_changes();
		settle(100);

		assert_cmpstr(paned.unstaged_added.get_text(), CompareOperator.EQ,
		              "+3");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_choosing_a_set_of_line_colours_recolours_the_lines()
{
	try
	{
		var repo = Repo.create();
		repo.commit("base");
		repo.git({"checkout", "--quiet", "-b", "beta"});
		repo.commit("beta one", "beta");
		repo.git({"checkout", "--quiet", "--detach", "master"});

		var window = opened(repo, {"refs/heads/master", "refs/heads/beta"});

		assert_cmpstr(line_hex(window, "beta one"), CompareOperator.EQ, "6c3566");

		application().activate_action("line-colours", new Variant.string("dictionary-1"));
		drain();

		assert_cmpstr(line_hex(window, "beta one"), CompareOperator.EQ, "ab2439");

		application().activate_action("line-colours", new Variant.string("default"));
		drain();

		assert_cmpstr(line_hex(window, "beta one"), CompareOperator.EQ, "6c3566");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_click_on_a_file_fills_the_window_and_escape_steps_back()
{
	try
	{
		var repo = two_files();
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID + ".preferences.interface");

		foreach (var orientation in new string[] { "vertical", "horizontal" })
		{
			settings.set_string("orientation", orientation);

			var window = opened(repo, {"refs/heads/master"});
			var paned = window.history.paned;

			click_row(window, 0, 2);
			click_widget(label_with(window.history.diff_view, "two files"));
			settle(300);

			assert_true(details_shown(window));
			assert_false(only_details_shown(window));

			var name = label_with(window.history.diff_view, "b");

			click_widget(name);
			settle(300);

			assert_true(only_details_shown(window));
			assert_true(((Gtk.Expander)name.get_ancestor(typeof(Gtk.Expander))).expanded);
			assert_cmpint(paned.box_details.get_allocated_width(), CompareOperator.EQ, paned.get_allocated_width());
			assert_cmpint(paned.box_details.get_allocated_height(), CompareOperator.EQ, paned.get_allocated_height());

			press_key("Escape");
			settle(100);

			assert_true(details_shown(window));
			assert_true(paned.commit_list_view.get_mapped());
			assert_true(paned.refs_list.get_mapped());

			press_key("Escape");
			settle(100);

			assert_false(details_shown(window));

			window.destroy();
		}

		settings.reset("orientation");
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_click_on_expand_all_fills_the_window()
{
	try
	{
		var repo = two_files();
		var window = opened(repo, {"refs/heads/master"});

		click_row(window, 0, 2);
		click_widget(label_with(window.history.diff_view, "Expand all"));
		settle(300);

		assert_true(only_details_shown(window));
		assert_true(((Gtk.Expander)label_with(window.history.diff_view, "c").get_ancestor(typeof(Gtk.Expander))).expanded);

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_click_on_one_of_several_picks_shows_it_alone()
{
	try
	{
		var repo = Repo.create();
		commit_two_files(repo, "first");
		commit_two_files(repo, "second");
		commit_two_files(repo, "third");

		var window = opened(repo, {"refs/heads/master"});
		var pause = Gtk.Settings.get_default().gtk_double_click_time;

		click_row(window, 0, 2);
		click_row_holding(window, 1, "shift");
		assert_cmpstr(picked(window), CompareOperator.EQ, "third,second");

		settle(pause);
		click_row(window, 1);

		assert_true(details_shown(window));
		assert_cmpstr(picked(window), CompareOperator.EQ, "second");
		assert_cmpstr(window.history.diff_view.commit.get_subject(), CompareOperator.EQ, "second");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_click_on_the_shown_commit_hides_the_pane()
{
	try
	{
		var repo = Repo.create();
		commit_two_files(repo, "first");
		commit_two_files(repo, "second");

		var window = opened(repo, {"refs/heads/master"});
		var pause = Gtk.Settings.get_default().gtk_double_click_time;

		click_row(window, 1, 2);
		assert_true(details_shown(window));

		settle(pause);
		click_row(window, 1);
		assert_false(details_shown(window));
		assert_cmpstr(window.history.selected.get_subject(), CompareOperator.EQ, "first");
		assert_cmpstr(lit_rows(window), CompareOperator.EQ, "first");

		click_row(window, 0, 2);
		click_row(window, 1);
		assert_true(details_shown(window));
		assert_cmpstr(window.history.diff_view.commit.get_subject(), CompareOperator.EQ, "first");

		settle(pause);
		click_row(window, 1);
		assert_false(details_shown(window));

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_click_selects_and_keeps_the_pane_as_it_is()
{
	try
	{
		var repo = Repo.create();
		commit_two_files(repo, "first");
		commit_two_files(repo, "second");
		commit_two_files(repo, "third");

		var window = opened(repo, {"refs/heads/master"});

		click_row(window, 0);
		assert_false(details_shown(window));
		assert_cmpstr(window.history.selected.get_subject(), CompareOperator.EQ, "third");

		click_row(window, 1);
		assert_false(details_shown(window));
		assert_cmpstr(window.history.selected.get_subject(), CompareOperator.EQ, "second");

		click_row(window, 1, 2);
		assert_true(details_shown(window));

		click_row(window, 2);
		assert_true(details_shown(window));
		assert_cmpstr(window.history.selected.get_subject(), CompareOperator.EQ, "first");
		assert_cmpstr(window.history.diff_view.commit.get_subject(), CompareOperator.EQ, "first");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_click_that_closes_a_file_keeps_the_refs_and_the_list()
{
	try
	{
		var repo = two_files();
		repo.commit("one file", "b", "more");

		var window = opened(repo, {"refs/heads/master"});
		var view = window.history.paned.commit_list_view;

		click_row(window, 1, 2);
		view.grab_focus();
		Gtk.test_widget_send_key(view, Gdk.Key.Up, 0);
		settle(300);

		var name = label_with(window.history.diff_view, "b");
		var expander = (Gtk.Expander)name.get_ancestor(typeof(Gtk.Expander));

		assert_cmpstr(window.history.selected.get_subject(), CompareOperator.EQ, "one file");
		assert_true(expander.expanded);
		assert_false(only_details_shown(window));

		click_widget(name);
		settle(300);

		assert_false(expander.expanded);
		assert_true(details_shown(window));
		assert_false(only_details_shown(window));

		click_widget(name);
		settle(300);

		assert_true(expander.expanded);
		assert_true(only_details_shown(window));

		press_key("Escape");
		settle(100);
		Gtk.test_widget_send_key(view, Gdk.Key.Down, 0);
		settle(300);
		click_widget(label_with(window.history.diff_view, "Expand all"));
		settle(300);

		assert_true(only_details_shown(window));

		press_key("Escape");
		settle(100);
		click_widget(label_with(window.history.diff_view, "Collapse all"));
		settle(300);

		assert_false(((Gtk.Expander)label_with(window.history.diff_view, "c").get_ancestor(typeof(Gtk.Expander))).expanded);
		assert_true(details_shown(window));
		assert_false(only_details_shown(window));

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_collapse_all_folds_every_run_and_expand_all_opens_them()
{
	try
	{
		var repo = collapse_repo();
		var window = opened(repo, {"refs/heads/master", "refs/heads/low"});

		collapse_item(window, "three", "Collapse all");

		assert_cmpstr(subjects_of(window), CompareOperator.EQ, "five,two");

		right_click(window, 0, 0, 200);

		assert_false(menu_item("Collapse all").sensitive);
		assert_true(menu_item("Expand all").sensitive);

		((Gtk.Menu)menu_item("Expand all").get_parent()).popdown();
		settle(100);
		collapse_item(window, "two", "Expand all");

		assert_cmpstr(subjects_of(window), CompareOperator.EQ, "five,four,three,two,one");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_columns_are_subject_lines_hash_author_and_date()
{
	try
	{
		var repo = Repo.create();
		repo.commit("first");

		var window = opened(repo, {"refs/heads/master"});

		assert_cmpstr(column_titles(window), CompareOperator.EQ, "Subject,Lines,Hash,Author,Date");
		assert_false(window.history.paned.commit_list_view.headers_visible);

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_ctrl_and_shift_pick_several_rows()
{
	try
	{
		var repo = Repo.create();
		commit_two_files(repo, "first");
		commit_two_files(repo, "second");
		commit_two_files(repo, "third");
		commit_two_files(repo, "fourth");

		var window = opened(repo, {"refs/heads/master"});

		click_row(window, 0, 2);
		click_row_holding(window, 2, "shift");

		assert_true(details_shown(window));
		assert_cmpstr(picked(window), CompareOperator.EQ, "fourth,third,second");
		assert_null(window.history.diff_view.commit);

		click_row_holding(window, 1, "ctrl");

		assert_true(details_shown(window));
		assert_cmpstr(picked(window), CompareOperator.EQ, "fourth,second");

		click_row_holding(window, 2, "ctrl");

		assert_true(details_shown(window));
		assert_cmpstr(picked(window), CompareOperator.EQ, "fourth");
		assert_cmpstr(window.history.diff_view.commit.get_subject(), CompareOperator.EQ, "fourth");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_dates_use_gitgs_wording()
{
	try
	{
		var repo = Repo.create();
		var now = "@%lld +0000".printf(new DateTime.now_utc().to_unix());
		var env = Environ.set_variable(Environ.get(), "GIT_AUTHOR_DATE", now, true);
		env = Environ.set_variable(env, "GIT_COMMITTER_DATE", now, true);
		env = Environ.set_variable(env, "GIT_CONFIG_GLOBAL", "/dev/null", true);

		string[] argv = { "git", "-C", repo.path.get_path(), "-c", "user.name=T", "-c", "user.email=t@e", "commit", "--quiet", "--allow-empty", "-m", "just now" };
		Process.spawn_sync(null, argv, env, SpawnFlags.SEARCH_PATH, null, null, null, null);

		var window = opened(repo, {"refs/heads/master"});
		var model = window.history.paned.commit_list_view.model;
		Gtk.TreeIter iter;
		Value date;

		assert_true(model.get_iter_first(out iter));
		model.get_value(iter, Gitg.CommitModelColumns.AUTHOR_DATE, out date);

		assert_cmpstr(date.get_string(), CompareOperator.EQ, "Now");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_detached_head_label_comes_first()
{
	try
	{
		var repo = Repo.create();
		repo.branched();
		repo.git({"checkout", "--quiet", "--detach", "master"});

		var window = opened(repo, {"HEAD", "refs/heads/master"});

		assert_cmpstr(labels(window.history, 0), CompareOperator.EQ, "HEAD,master");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_double_click_on_a_one_file_commit_keeps_the_refs_and_the_list()
{
	try
	{
		var repo = two_files();
		repo.commit("one file", "b", "more");

		var window = opened(repo, {"refs/heads/master"});
		var view = window.history.paned.commit_list_view;

		click_row(window, 1, 2);

		assert_cmpstr(window.history.selected.get_subject(), CompareOperator.EQ, "two files");
		assert_true(details_shown(window));
		assert_false(only_details_shown(window));

		click_row(window, 0);

		assert_cmpstr(window.history.selected.get_subject(), CompareOperator.EQ, "one file");
		assert_true(details_shown(window));
		assert_false(only_details_shown(window));

		view.grab_focus();
		Gtk.test_widget_send_key(view, Gdk.Key.Return, 0);
		settle(100);

		assert_false(details_shown(window));

		click_row(window, 0, 2);
		settle(300);

		assert_true(details_shown(window));
		assert_false(only_details_shown(window));

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_double_click_shows_and_hides_the_pane()
{
	try
	{
		var repo = Repo.create();
		commit_two_files(repo, "first");
		commit_two_files(repo, "second");

		var window = opened(repo, {"refs/heads/master"});

		click_row(window, 1, 2);
		assert_true(details_shown(window));
		assert_cmpstr(window.history.selected.get_subject(), CompareOperator.EQ, "first");

		click_row(window, 1, 2);
		assert_false(details_shown(window));

		click_row(window, 0, 2);
		assert_true(details_shown(window));

		click_row(window, 1, 2);
		assert_true(details_shown(window));
		assert_cmpstr(window.history.selected.get_subject(), CompareOperator.EQ, "first");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_each_repository_keeps_its_own_column_widths()
{
	try
	{
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.history");
		var sizes = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.window");
		var first = Repo.create();
		var second = Repo.create();

		first.commit("first");
		second.commit("first");
		settings.reset("column-widths");
		sizes.set_value("size", new Variant("(ii)", 1180, 600));

		var window = opened(first, {"refs/heads/master"});

		settle(400);
		drag_subject_edge(window, -50);

		var narrowed = window.history.paned.column_subject.width;

		window.destroy();
		window = opened(second, {"refs/heads/master"});
		settle(400);
		drag_subject_edge(window, -100);

		var narrowest = window.history.paned.column_subject.width;

		assert_cmpint(narrowest, CompareOperator.NE, narrowed);

		window.destroy();
		window = opened(first, {"refs/heads/master"});
		settle(400);

		assert_cmpint(window.history.paned.column_subject.width, CompareOperator.EQ, narrowed);

		window.destroy();
		window = opened(second, {"refs/heads/master"});
		settle(400);

		assert_cmpint(window.history.paned.column_subject.width, CompareOperator.EQ, narrowest);

		settings.reset("column-widths");
		sizes.reset("size");
		window.destroy();
		first.remove();
		second.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_enter_on_a_one_file_commit_fills_the_window()
{
	try
	{
		var repo = two_files();
		repo.commit("one file", "b", "more");

		var window = opened(repo, {"refs/heads/master"});
		var view = window.history.paned.commit_list_view;

		click_row(window, 0);
		view.grab_focus();
		Gtk.test_widget_send_key(view, Gdk.Key.Return, 0);
		settle(300);

		assert_cmpstr(window.history.selected.get_subject(), CompareOperator.EQ, "one file");
		assert_true(only_details_shown(window));

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_enter_shows_the_pane_at_the_middle_and_hides_it()
{
	try
	{
		var repo = two_files();

		var window = opened(repo, {"refs/heads/master"});
		var view = window.history.paned.commit_list_view;
		var panels = window.history.paned.paned_panels;

		view.grab_focus();
		Gtk.test_widget_send_key(view, Gdk.Key.Return, 0);
		settle(100);

		assert_true(details_shown(window));
		assert_cmpint((panels.position - panels.get_allocated_height() / 2).abs(), CompareOperator.LE, 4);

		panels.position = 100;
		Gtk.test_widget_send_key(view, Gdk.Key.Return, 0);
		settle(100);

		assert_false(details_shown(window));

		Gtk.test_widget_send_key(view, Gdk.Key.Return, 0);
		settle(100);

		assert_true(details_shown(window));
		assert_cmpint((panels.position - panels.get_allocated_height() / 2).abs(), CompareOperator.LE, 4);

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_escape_closes_the_pane_then_the_search_bar()
{
	try
	{
		var repo = two_files();

		var window = opened(repo, {"refs/heads/master"});
		var view = window.history.paned.commit_list_view;

		view.grab_focus();
		Gtk.test_widget_send_key(view, Gdk.Key.Return, 0);
		settle(100);

		window.history.search_visible = true;
		view.grab_focus();
		settle(50);

		Gtk.test_widget_send_key(view, Gdk.Key.Escape, 0);
		settle(100);

		assert_false(details_shown(window));
		assert_true(window.history.search_visible);

		Gtk.test_widget_send_key(view, Gdk.Key.Escape, 0);
		settle(100);

		assert_false(window.history.search_visible);

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_escape_closes_the_pane_when_nothing_has_the_focus()
{
	try
	{
		var repo = two_files();

		var window = opened(repo, {"refs/heads/master"});

		click_row(window, 0, 2);
		window.history.paned.paned_panels.position = 0;
		settle(100);

		assert_true(details_shown(window));
		assert_null(window.get_focus());

		press_key("Escape");
		settle(100);

		assert_false(details_shown(window));

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_hash_column_shows_the_short_hash()
{
	try
	{
		var repo = Repo.create();
		var sha = repo.commit("first");

		var window = opened(repo, {"refs/heads/master"});
		var view = window.history.paned.commit_list_view;
		var column = view.get_column(2);
		var cell = (Gtk.CellRendererText)column.get_cells().data;
		Gtk.TreeIter iter;

		assert_true(view.model.get_iter_first(out iter));
		column.cell_set_cell_data(view.model, iter, false, false);

		assert_cmpstr(cell.text, CompareOperator.EQ, sha.substring(0, 7));

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_hide_line_from_a_commit_below_the_tip_hides_the_whole_line()
{
	try
	{
		var repo = Repo.create();
		repo.stacked();

		var window = opened(repo, {"refs/heads/master", "refs/heads/pipeline", "refs/heads/readme", "refs/heads/solver", "refs/heads/tools"});
		var width = window.history.paned.commit_list_view.get_column(0).get_width();

		right_click(window, row_of(window, "tools two"), 0, width - 10);

		var item = menu_item("Hide line");

		assert_nonnull(item);
		item.activate();
		((Gtk.Menu)item.get_parent()).popdown();
		settle(300);

		assert_cmpstr(subjects_of(window), CompareOperator.EQ, "master two,master one,split,root");

		right_click(window, row_of(window, "master one"), 0, width - 10);

		assert_nonnull(menu_item("Copy hash"));
		assert_null(menu_item("Hide line"));

		((Gtk.Menu)menu_item("Copy hash").get_parent()).popdown();
		settle(100);
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_hide_line_hides_the_line_and_the_lines_that_split_off_it()
{
	try
	{
		var repo = Repo.create();
		repo.stacked();

		var window = opened(repo, {"refs/heads/master", "refs/heads/pipeline", "refs/heads/readme", "refs/heads/solver", "refs/heads/tools"});
		var note = window.history.paned.hidden_note;

		assert_false(note.visible);

		hide_line(window, "tools");

		assert_cmpstr(subjects_of(window), CompareOperator.EQ, "master two,master one,split,root");
		assert_cmpstr(ticked_names(window), CompareOperator.EQ, "refs/heads/master");
		assert_true(note.visible);
		assert_cmpstr(note.get_text(), CompareOperator.EQ, "1 line hidden. Show");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_hide_line_on_a_split_hides_only_the_split()
{
	try
	{
		var repo = Repo.create();
		repo.stacked();

		var window = opened(repo, {"refs/heads/master", "refs/heads/pipeline", "refs/heads/readme", "refs/heads/solver", "refs/heads/tools"});

		hide_line(window, "readme");

		assert_false("readme one" in subjects_of(window));
		assert_true("tools four" in subjects_of(window));
		assert_cmpstr(ticked_names(window), CompareOperator.EQ, "refs/heads/master,refs/heads/pipeline,refs/heads/solver,refs/heads/tools");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_history_settings_keep_the_top_row()
{
	try
	{
		var repo = side_branch();
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID + ".preferences.history");
		var window = opened(repo, {"refs/heads/master"});

		scroll_to_row(window, "base 30", 10);
		settle(100);
		assert_cmpstr(top_row(window), CompareOperator.EQ, "base 30 -10");

		settings.set_boolean("mainline-head", true);
		settle(100);
		assert_cmpstr(top_row(window), CompareOperator.EQ, "base 30 -10");

		settings.set_boolean("topological-order", true);
		settle(100);
		assert_cmpstr(top_row(window), CompareOperator.EQ, "base 30 -10");

		settings.reset("mainline-head");
		settings.reset("topological-order");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_history_settings_redraw_the_list()
{
	try
	{
		var repo = Repo.create();
		repo.commit("base");
		repo.commit("master one");
		repo.git({"checkout", "--quiet", "-b", "side", "master~1"});
		repo.commit("side one", "side");
		repo.commit("side two", "side");
		repo.checkout("master");
		repo.commit("master two");
		repo.checkout("side");

		var settings = new Settings(Gitrlf.Config.APPLICATION_ID + ".preferences.history");
		var window = opened(repo, {"refs/heads/master", "refs/heads/side"});
		var by_time = subjects_of(window);

		assert_cmpstr(by_time, CompareOperator.EQ, "master two,side two,side one,master one,base");
		assert_cmpuint(lane_of(window, "side two"), CompareOperator.EQ, 0);

		settings.set_boolean("mainline-head", false);
		drain();
		assert_cmpuint(lane_of(window, "side two"), CompareOperator.EQ, 1);

		settings.set_boolean("topological-order", true);
		drain();
		assert_cmpstr(subjects_of(window), CompareOperator.NE, by_time);

		settings.reset("mainline-head");
		settings.reset("topological-order");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_left_pane_is_never_cut_off()
{
	try
	{
		var repo = Repo.create();
		repo.branched();

		var window = opened(repo, {"refs/heads/master"});
		window.history.paned.paned_sidebar.position = 40;

		for (var i = 0; i < 20; i++)
		{
			drain();
			Thread.usleep(10000);
		}

		int x;
		int y;
		window.history.paned.filter.translate_coordinates(window, 0, 0, out x, out y);

		assert_cmpint(x, CompareOperator.GE, 0);

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_lines_column_holds_four_digits_a_side()
{
	try
	{
		var repo = Repo.create();
		var before = new StringBuilder();
		var after = new StringBuilder();

		for (var i = 0; i < 9999; i++)
		{
			before.append("a %d\n".printf(i));
			after.append("b %d\n".printf(i));
		}

		repo.commit_bytes("before", "file", before.str.data);
		repo.commit_bytes("after", "file", after.str.data);

		var window = opened(repo, {"refs/heads/master"});
		var view = window.history.paned.commit_list_view;
		var column = view.get_column(1);
		var cells = column.get_cells();
		var width = column.get_width();
		Gdk.Rectangle row;
		Gtk.TreeIter iter;
		int left;
		int right;
		int start;
		int end;
		int digit;

		assert_true(view.model.get_iter_first(out iter));
		assert_cmpstr(lines_text(view, iter), CompareOperator.EQ,
		              "+9999,-9999");

		settle(300);
		view.get_cell_area(view.model.get_path(iter), column, out row);
		lines_text(view, iter);
		text_span(view, iter, (Gtk.CellRendererText)cells.first().data,
		          out left, out right);
		text_span(view, iter, (Gtk.CellRendererText)cells.last().data,
		          out start, out end);
		view.create_pango_layout("0").get_pixel_size(out digit, null);

		assert_cmpint(column.get_width(), CompareOperator.EQ, width);
		assert_cmpint(left - row.x, CompareOperator.GE, digit);
		assert_cmpint(left - row.x, CompareOperator.LE, digit + 6);
		assert_cmpint(row.x + row.width - end, CompareOperator.GE, digit);
		assert_cmpint(row.x + row.width - end, CompareOperator.LE, digit + 6);

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_lines_column_is_coloured_on_the_row_selected_at_the_start()
{
	try
	{
		var repo = counts_repo();
		var window = opened(repo, {"refs/heads/master"});
		var view = window.history.paned.commit_list_view;
		var cells = view.get_column(1).get_cells();
		Gtk.TreeIter iter;

		assert_true(view.model.get_iter_first(out iter));
		assert_true(view.get_selection().iter_is_selected(iter));

		lines_text(view, iter);

		assert_cmpstr(tint(view, iter, cells.first().data),
		              CompareOperator.EQ, "green");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_lines_column_is_plain_on_a_picked_row()
{
	try
	{
		var repo = counts_repo();
		var window = opened(repo, {"refs/heads/master"});
		var view = window.history.paned.commit_list_view;
		var cells = view.get_column(1).get_cells();
		Gtk.TreeIter iter;

		assert_true(view.model.get_iter_first(out iter));
		assert_true(view.model.iter_next(ref iter));

		lines_text(view, iter);
		click_row(window, 1);

		assert_cmpstr(tint(view, iter, cells.first().data),
		              CompareOperator.EQ, "green 0, red 0");
		assert_cmpstr(tint(view, iter, cells.last().data),
		              CompareOperator.EQ, "green 0, red 0");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_lines_column_keeps_its_counts_at_its_left_edge()
{
	try
	{
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.history");
		var sizes = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.window");
		var repo = counts_repo();

		settings.reset("column-widths");
		sizes.set_value("size", new Variant("(ii)", 1180, 600));

		var window = opened(repo, {"refs/heads/master"});
		var view = window.history.paned.commit_list_view;
		var cells = view.get_column(1).get_cells();
		var added = (Gtk.CellRendererText)cells.first().data;
		var removed = (Gtk.CellRendererText)cells.last().data;
		var width = view.get_column(1).width;
		Gtk.TreeIter iter;
		int left;
		int start;
		int moved_left;
		int moved_start;
		int end;

		settle(400);
		assert_true(view.model.iter_nth_child(out iter, null, 1));
		assert_cmpstr(lines_text(view, iter), CompareOperator.EQ, "+1,-2");
		text_span(view, iter, added, out left, out end);
		text_span(view, iter, removed, out start, out end);

		drag_edge(window, 1, 60);
		lines_text(view, iter);
		text_span(view, iter, added, out moved_left, out end);
		text_span(view, iter, removed, out moved_start, out end);

		assert_cmpint(view.get_column(1).width, CompareOperator.EQ, width + 60);
		assert_cmpint(moved_left, CompareOperator.EQ, left);
		assert_cmpint(moved_start, CompareOperator.EQ, start);

		settings.reset("column-widths");
		sizes.reset("size");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_lines_column_sets_the_two_numbers_either_side_of_one_line()
{
	try
	{
		var repo = counts_repo();
		var window = opened(repo, {"refs/heads/master"});
		var view = window.history.paned.commit_list_view;
		var cells = view.get_column(1).get_cells();
		var added = (Gtk.CellRendererText)cells.first().data;
		var removed = (Gtk.CellRendererText)cells.last().data;
		var ends = new Gee.HashSet<int>();
		var starts = new Gee.HashSet<int>();
		Gtk.TreeIter iter;

		count_rows(view);
		assert_true(view.model.get_iter_first(out iter));

		do
		{
			int left;
			int right;
			int start;
			int end;

			lines_text(view, iter);
			text_span(view, iter, added, out left, out right);
			ends.add(right);

			if (removed.text != null)
			{
				text_span(view, iter, removed, out start, out end);
				starts.add(start);
				assert_cmpint(start - right, CompareOperator.LE, 8);
			}
		}
		while (view.model.iter_next(ref iter));

		assert_cmpint(ends.size, CompareOperator.EQ, 1);
		assert_cmpint(starts.size, CompareOperator.EQ, 1);

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_lines_column_shows_a_zero_as_plus_or_minus_0()
{
	try
	{
		var repo = counts_repo();
		var window = opened(repo, {"refs/heads/master"});
		var view = window.history.paned.commit_list_view;
		Gtk.TreeIter iter;

		assert_true(view.model.get_iter_first(out iter));
		assert_cmpstr(lines_text(view, iter), CompareOperator.EQ, "+9999,-0");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_lines_column_shows_added_in_green_and_removed_in_red()
{
	try
	{
		var repo = counts_repo();
		var window = opened(repo, {"refs/heads/master"});
		var view = window.history.paned.commit_list_view;
		var cells = view.get_column(1).get_cells();
		Gtk.TreeIter iter;

		assert_true(view.model.get_iter_first(out iter));
		assert_true(view.model.iter_next(ref iter));

		lines_text(view, iter);

		assert_cmpstr(tint(view, iter, cells.first().data),
		              CompareOperator.EQ, "green");
		assert_cmpstr(tint(view, iter, cells.last().data),
		              CompareOperator.EQ, "red");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_lines_column_shows_the_added_and_removed_lines()
{
	try
	{
		var repo = Repo.create();

		repo.commit("first");
		repo.commit_bytes("second", "file", "a\nb\n".data);

		var window = opened(repo, {"refs/heads/master"});
		var view = window.history.paned.commit_list_view;
		Gtk.TreeIter iter;

		assert_true(view.model.get_iter_first(out iter));

		assert_cmpstr(lines_text(view, iter), CompareOperator.EQ, "+2,-1");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_local_branch_labels_come_before_remote_ones()
{
	try
	{
		var repo = Repo.create();
		repo.commit("first");
		repo.branch("side");
		repo.git({"tag", "v1"});
		repo.git({"pack-refs", "--all"});
		repo.git({"update-ref", "refs/remotes/origin/side", "HEAD"});
		repo.git({"update-ref", "refs/remotes/origin/master", "HEAD"});

		var window = opened(repo, {"refs/heads/master", "refs/heads/side", "refs/remotes/origin/master", "refs/remotes/origin/side", "refs/tags/v1"});

		assert_cmpstr(labels(window.history, 0), CompareOperator.EQ, "master,side,origin/master,origin/side,v1");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_no_button_covers_the_full_diff()
{
	try
	{
		var repo = two_files();
		var window = opened(repo, {"refs/heads/master"});
		var view = window.history.diff_view;

		click_row(window, 0, 2);
		click_widget(label_with(view, "b"));
		settle(300);

		assert_true(only_details_shown(window));

		foreach (var widget in find_all(window.history.paned.box_details,
		                                typeof(Gtk.Button)))
		{
			int x;
			int y;

			if (!widget.get_mapped() || widget.is_ancestor(view))
			{
				continue;
			}

			widget.translate_coordinates(view, 0, 0, out x, out y);

			assert_false(x < view.get_allocated_width()
			             && y < view.get_allocated_height()
			             && x + widget.get_allocated_width() > 0
			             && y + widget.get_allocated_height() > 0);
		}

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_no_line_has_the_colours_of_a_remote_or_a_tag()
{
	application();

	var context = new Gtk.TreeView().get_style_context();
	var lanes = lane_colours();
	string[] shades = { "chameleon1", "chameleon2", "chameleon3", "orange1", "orange2", "orange3", "chocolate1", "chocolate2", "chocolate3" };

	foreach (var kind in new string[] { "remote", "tag" })
	{
		assert_false(kind_fill(context, kind).to_string() in lanes);
	}

	foreach (var name in shades)
	{
		Gdk.RGBA shade;

		assert_true(context.lookup_color(name, out shade));
		assert_false(shade.to_string() in lanes);
	}
}

private static void test_no_line_has_the_colours_of_the_stash_or_the_changes()
{
	application();

	var context = new Gtk.TreeView().get_style_context();
	var lanes = lane_colours();
	string[] shades = { "butter2", "butter3" };

	foreach (var kind in new string[] { "stash", "changes-label" })
	{
		assert_false(kind_fill(context, kind).to_string() in lanes);
	}

	foreach (var name in shades)
	{
		Gdk.RGBA shade;

		assert_true(context.lookup_color(name, out shade));
		assert_false(shade.to_string() in lanes);
	}
}

private static void test_opening_another_repository_in_the_window_brings_its_own_column_widths()
{
	try
	{
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.history");
		var sizes = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.window");
		var first = Repo.create();
		var second = Repo.create();

		first.commit("first");
		second.commit("first");
		settings.reset("column-widths");
		sizes.set_value("size", new Variant("(ii)", 1180, 600));

		var window = opened(first, {"refs/heads/master"});

		settle(400);
		drag_subject_edge(window, 300);

		var widened = window.history.paned.column_subject.width;

		window.open_repository(Gitrlf.Application.discover_repository(second.path));
		settle(400);

		assert_false(scrolls_sideways(window));

		window.open_repository(Gitrlf.Application.discover_repository(first.path));
		settle(400);

		assert_cmpint(window.history.paned.column_subject.width, CompareOperator.EQ, widened);

		settings.reset("column-widths");
		sizes.reset("size");
		window.destroy();
		first.remove();
		second.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_path_bar_and_path_notice()
{
	try
	{
		var repo = Repo.create();
		repo.commit("a one", "a");
		repo.git({"checkout", "--quiet", "--orphan", "lonely"});
		repo.git({"rm", "--quiet", "-rf", "."});
		repo.commit("b only", "b");
		repo.checkout("master");

		var window = opened(repo, {"refs/heads/lonely"}, {"a", "b c"});

		assert_cmpstr(window.history.path_bar_text, CompareOperator.EQ, "Only commits that change a, b c");

		window.destroy();

		window = opened(repo, {"refs/heads/lonely"}, {"a"});

		for (var i = 0; i < 300 && window.history.notice_text.has_prefix("Reading"); i++)
		{
			drain();
			Thread.usleep(10000);
		}

		assert_cmpstr(window.history.list_page, CompareOperator.EQ, "notice");
		assert_cmpstr(window.history.notice_text, CompareOperator.EQ, "No ticked ref reaches a commit that changes a.");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_picks_are_kept_across_a_tick()
{
	try
	{
		var repo = Repo.create();
		repo.branched();

		var window = opened(repo, {"refs/heads/master"});
		var activity = window.history;
		var selection = activity.paned.commit_list_view.get_selection();

		selection.unselect_all();
		selection.select_path(new Gtk.TreePath.from_indices(row_of(window, "master four")));
		selection.select_path(new Gtk.TreePath.from_indices(row_of(window, "fix one")));
		settle(300);

		var ticks = activity.ticks;
		ticks.add("refs/heads/feature/scan");
		activity.set_ticks(ticks);
		settle(300);

		assert_cmpstr(picked(window), CompareOperator.EQ, "master four,fix one");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_refs_filter_waits_for_enter()
{
	try
	{
		var repo = Repo.create();
		repo.commit("first");

		var window = opened(repo, {"refs/heads/master"});
		var filter = window.history.paned.filter;
		var master = row(window.history.paned.refs_list, "master");

		filter.text = "zzz";
		settle(400);

		assert_true(master.get_child_visible());

		filter.activate();
		settle(400);

		assert_false(master.get_child_visible());

		filter.text = "";
		settle(400);

		assert_false(master.get_child_visible());

		filter.activate();
		settle(400);

		assert_true(master.get_child_visible());

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_refs_that_cannot_be_read_leave_no_old_rows()
{
	try
	{
		var first = Repo.create();
		first.branched();

		var broken = Repo.create();
		broken.commit("first");
		broken.branch("other");
		broken.git({"pack-refs", "--all"});
		FileUtils.set_contents(broken.path.get_child(".git").get_child("packed-refs").get_path(), "garbage\n");

		var window = opened(first, {"refs/heads/master"});
		window.open_repository(Gitrlf.Application.discover_repository(broken.path));
		drain();

		assert_cmpint(window.history.rows().length, CompareOperator.EQ, 0);
		assert_true(window.error_shown);

		window.destroy();
		first.remove();
		broken.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_right_click_on_a_label_copies_its_name()
{
	try
	{
		var sizes = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.window");
		var repo = Repo.create();
		repo.commit("first");
		repo.branch("feature/scan");
		sizes.set_value("size", new Variant("(ii)", 1180, 600));

		var window = opened(repo, {"refs/heads/master", "refs/heads/feature/scan"});
		var clipboard = Gtk.Clipboard.get(Gdk.SELECTION_CLIPBOARD);
		var width = window.history.paned.commit_list_view.get_column(0).get_width();

		right_click(window, 0, 0, width - 10);
		assert_cmpstr(copy_item().label, CompareOperator.EQ, "Copy hash");
		((Gtk.Menu)copy_item().get_parent()).popdown();
		settle(100);

		right_click(window, 0, 0, label_x(window, 0, "feature/scan"));

		var item = copy_item();
		assert_nonnull(item);
		assert_cmpstr(item.label, CompareOperator.EQ, "Copy name");

		item.activate();
		((Gtk.Menu)item.get_parent()).popdown();
		settle(100);

		assert_cmpstr(clipboard.wait_for_text(), CompareOperator.EQ, "feature/scan");

		sizes.reset("size");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_copy_hash_copies_every_pick()
{
	try
	{
		var repo = Repo.create();
		var first = repo.commit("first");
		var second = repo.commit("second");
		repo.commit("third");

		var window = opened(repo, {"refs/heads/master"});
		var clipboard = Gtk.Clipboard.get(Gdk.SELECTION_CLIPBOARD);

		click_row(window, row_of(window, "second"));
		click_row_holding(window, row_of(window, "first"), "shift");
		right_click(window, row_of(window, "first"), 1, 20);

		var item = copy_item();
		assert_cmpstr(item.label, CompareOperator.EQ, "Copy 2 hashes");

		item.activate();
		((Gtk.Menu)item.get_parent()).popdown();
		settle(100);

		assert_cmpstr(clipboard.wait_for_text(), CompareOperator.EQ,
		              second + "\n" + first);

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_copy_name_copies_the_labels_of_every_pick()
{
	try
	{
		var sizes = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.window");
		var repo = Repo.create();
		repo.commit("first");
		repo.branch("one");
		repo.commit("second");
		repo.branch("two");
		repo.git({"tag", "v2"});
		repo.commit("third");
		sizes.set_value("size", new Variant("(ii)", 1180, 600));

		var window = opened(repo, {"refs/heads/master", "refs/heads/one",
		                           "refs/heads/two", "refs/tags/v2"});
		var clipboard = Gtk.Clipboard.get(Gdk.SELECTION_CLIPBOARD);
		var row = row_of(window, "second");

		click_row(window, row);
		click_row_holding(window, row_of(window, "first"), "shift");
		right_click(window, row, 0, label_x(window, row, "two"));

		var item = copy_item();
		assert_cmpstr(item.label, CompareOperator.EQ, "Copy 2 names");

		item.activate();
		((Gtk.Menu)item.get_parent()).popdown();
		settle(100);

		assert_cmpstr(clipboard.wait_for_text(), CompareOperator.EQ,
		              "two\none");

		sizes.reset("size");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_right_click_on_the_hash_copies_the_full_hash()
{
	try
	{
		var repo = Repo.create();
		var sha = repo.commit("first");
		repo.commit("second");

		var window = opened(repo, {"refs/heads/master"});
		var clipboard = Gtk.Clipboard.get(Gdk.SELECTION_CLIPBOARD);
		assert_cmpstr(window.history.selected.get_subject(), CompareOperator.EQ, "second");

		right_click(window, 1, 1, 20);

		var item = copy_item();
		assert_nonnull(item);
		assert_cmpstr(item.label, CompareOperator.EQ, "Copy hash");

		item.activate();
		((Gtk.Menu)item.get_parent()).popdown();
		settle(100);

		assert_cmpstr(clipboard.wait_for_text(), CompareOperator.EQ, sha);
		assert_cmpstr(window.history.selected.get_subject(), CompareOperator.EQ, "second");
		assert_false(details_shown(window));

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_row_is_drawn_before_its_diff_is_built()
{
	try
	{
		var repo = Repo.create();
		commit_two_files(repo, "first");
		commit_two_files(repo, "second");

		var window = opened(repo, {"refs/heads/master"});
		var view = window.history.paned.commit_list_view;

		view.grab_focus();
		Gtk.test_widget_send_key(view, Gdk.Key.Return, 0);
		settle(300);

		assert_true(details_shown(window));
		assert_cmpstr(window.history.diff_view.commit.get_subject(), CompareOperator.EQ, "second");

		string? shown_at_draw = null;

		view.draw.connect_after(() => {
			if (shown_at_draw == null)
			{
				shown_at_draw = window.history.diff_view.commit.get_subject();
			}

			return false;
		});

		view.set_cursor(new Gtk.TreePath.from_indices(1), null, false);
		settle(300);

		assert_cmpstr(shown_at_draw, CompareOperator.EQ, "second");
		assert_cmpstr(window.history.diff_view.commit.get_subject(), CompareOperator.EQ, "first");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_selection_is_kept_across_a_tick()
{
	try
	{
		var repo = Repo.create();
		repo.branched();

		var window = opened(repo, {"refs/heads/master"});
		var activity = window.history;

		activity.jump("refs/heads/fix/stamp");
		assert_cmpstr(activity.selected.get_subject(), CompareOperator.EQ, "fix two");

		var ticks = activity.ticks;
		ticks.add("refs/heads/feature/scan");
		activity.set_ticks(ticks);
		assert_cmpstr(activity.selected.get_subject(), CompareOperator.EQ, "fix two");

		activity.jump("refs/heads/feature/scan");
		assert_cmpstr(activity.selected.get_subject(), CompareOperator.EQ, "feature one");

		ticks = activity.ticks;
		ticks.remove("refs/heads/feature/scan");
		activity.set_ticks(ticks);
		assert_cmpstr(activity.selected.get_subject(), CompareOperator.EQ, "master four");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_selection_with_the_pane_hidden_builds_no_diff()
{
	try
	{
		var repo = Repo.create();
		commit_two_files(repo, "first");
		commit_two_files(repo, "second");

		var window = opened(repo, {"refs/heads/master"});
		var view = window.history.paned.commit_list_view;

		view.set_cursor(new Gtk.TreePath.from_indices(1), null, false);
		settle(300);

		assert_false(details_shown(window));
		assert_null(window.history.diff_view.commit);

		view.grab_focus();
		Gtk.test_widget_send_key(view, Gdk.Key.Return, 0);
		settle(300);

		assert_true(details_shown(window));
		assert_cmpstr(window.history.diff_view.commit.get_subject(), CompareOperator.EQ, "first");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_show_line_in_the_refs_panel_brings_back_its_line()
{
	try
	{
		var repo = Repo.create();
		repo.stacked();

		var window = opened(repo, {"refs/heads/master", "refs/heads/pipeline", "refs/heads/readme", "refs/heads/solver", "refs/heads/tools"});
		var list = window.history.paned.refs_list;

		hide_line(window, "tools");

		click_widget(row(list, "master"), 3);
		settle(300);
		assert_null(menu_item("Show line"));
		((Gtk.Menu)menu_item("Copy name").get_parent()).popdown();
		settle(100);

		click_widget(row(list, "solver"), 3);
		settle(300);

		var item = menu_item("Show line");

		assert_nonnull(item);
		item.activate();
		((Gtk.Menu)item.get_parent()).popdown();
		settle(300);

		assert_cmpstr(ticked_names(window), CompareOperator.EQ, "refs/heads/master,refs/heads/pipeline,refs/heads/readme,refs/heads/solver,refs/heads/tools");
		assert_false(window.history.paned.hidden_note.visible);

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_show_on_the_note_brings_back_every_hidden_line()
{
	try
	{
		var repo = Repo.create();
		repo.stacked();

		var window = opened(repo, {"refs/heads/master", "refs/heads/pipeline", "refs/heads/readme", "refs/heads/solver", "refs/heads/tools"});
		var note = window.history.paned.hidden_note;

		hide_line(window, "readme");
		hide_line(window, "tools");

		assert_cmpstr(note.get_text(), CompareOperator.EQ, "2 lines hidden. Show");

		note.activate_link("show");
		drain();

		assert_cmpstr(ticked_names(window), CompareOperator.EQ, "refs/heads/master,refs/heads/pipeline,refs/heads/readme,refs/heads/solver,refs/heads/tools");
		assert_false(note.visible);

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_sidebar_fits_every_ref_up_to_fifty_characters()
{
	try
	{
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.history");
		var tag = "a-tag-in-the-folded-group-of-forty-three-ch";
		var branch = "a-branch-whose-name-runs-past-the-fifty-characters-that-the-pane-allows";
		var repo = Repo.create();

		repo.commit("first");
		repo.git({"tag", tag});
		repo.branch(branch);
		settings.reset("paned-sidebar-dragged");
		settings.reset("paned-sidebar-position");

		var window = opened(repo, {"refs/heads/master"});
		var refs = window.history.paned.refs_list;

		foreach (var header in find_all(refs, typeof(Gitrlf.RefsHeader)))
		{
			((Gitrlf.RefsHeader)header).expanded = true;
		}

		settle(400);

		assert_false(label_with(refs, tag).get_layout().is_ellipsized());
		assert_true(label_with(refs, branch).get_layout().is_ellipsized());

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_sidebar_layout()
{
	try
	{
		var repo = Repo.create();
		repo.commit("first");

		var window = opened(repo, {"refs/heads/master"});
		var sidebar = (Gtk.Box)window.history.paned.paned_sidebar.get_child1();
		var kinds = new string[0];

		foreach (var child in sidebar.get_children())
		{
			kinds += child.get_type().name();
		}

		assert_cmpstr(string.joinv(",", kinds), CompareOperator.EQ, "GtkBox,GtkSeparator,GtkScrolledWindow,GtkSeparator,GtkLabel,GtkLabel");

		var controls = ((Gtk.Box)sidebar.get_children().nth_data(0)).get_children();
		var buttons = ((Gtk.Box)controls.nth_data(1)).get_children();

		assert_true(controls.nth_data(0) is Gtk.SearchEntry);
		assert_cmpstr(((Gtk.Button)buttons.nth_data(0)).label, CompareOperator.EQ, "All");
		assert_cmpstr(((Gtk.Button)buttons.nth_data(1)).label, CompareOperator.EQ, "None");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_sidebar_position_is_kept()
{
	try
	{
		var repo = Repo.create();
		repo.commit("first");

		var settings = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.history");
		settings.set_boolean("paned-sidebar-dragged", true);
		settings.set_int("paned-sidebar-position", 231);

		var window = opened(repo, {"refs/heads/master"});

		assert_cmpint(window.history.paned.paned_sidebar.position, CompareOperator.EQ, 231);

		settings.reset("paned-sidebar-dragged");
		settings.reset("paned-sidebar-position");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_summary_counts_rows_of_commits()
{
	try
	{
		var repo = Repo.create();
		repo.branched();

		var window = opened(repo, {"refs/heads/feature/scan"});

		assert_cmpstr(window.history.summary_text, CompareOperator.EQ, "Showing 3 of 8 commits");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_branch_labels_on_a_commit_take_the_colour_of_its_line()
{
	try
	{
		var sizes = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.window");
		var repo = Repo.create();
		repo.commit("first");
		repo.git({"checkout", "--quiet", "-b", "beta"});
		repo.commit("second");
		repo.branch("alpha");
		repo.checkout("master");
		sizes.set_value("size", new Variant("(ii)", 1180, 600));

		var window = opened(repo, {"refs/heads/master", "refs/heads/alpha", "refs/heads/beta"});
		var line = line_hex(window, "second");

		assert_cmpstr(line, CompareOperator.NE, "204a87");
		assert_cmpstr(label_fill(window, 0, "alpha"), CompareOperator.EQ, line);
		assert_cmpstr(label_fill(window, 0, "beta"), CompareOperator.EQ, line);
		assert_cmpstr(line_hex(window, "first"), CompareOperator.EQ, "204a87");
		assert_cmpstr(label_fill(window, 1, "master"), CompareOperator.EQ, "204a87");

		repo.checkout("beta");
		window.history.refresh();
		drain();

		assert_cmpstr(label_fill(window, 0, "alpha"), CompareOperator.EQ, "204a87");
		assert_cmpstr(label_fill(window, 0, "beta"), CompareOperator.EQ, "204a87");
		assert_cmpstr(label_fill(window, 1, "master"), CompareOperator.EQ, "204a87");

		window.destroy();
		sizes.reset("size");
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_branch_labels_take_the_text_tone_of_their_fill()
{
	try
	{
		application();

		var repo = Repo.create();
		repo.commit("first");
		repo.branch("side");
		repo.git({"tag", "v1"});

		var repository = Gitrlf.Repository.open(Gitrlf.Application.discover_repository(repo.path));
		var view = new Gtk.TreeView();
		var width = 120;
		var height = 23;
		var middle = height / 2;
		var light = lane_colour(5);
		var purple = lane_colour(0);
		var sky = lane_colour(1);
		int darkest;
		int lightest;

		var on_light = pill_of(repository, view, "refs/heads/side", light, width, height);
		var fill = pixel_at(on_light, right_end(on_light, middle) - 3, middle);
		ink_range(on_light, middle, out darkest, out lightest);

		assert_true(close_to(fill, rgba_of(light)));
		assert_cmpint(darkest, CompareOperator.LT, ink_of(fill) - 48);
		assert_cmpint(lightest, CompareOperator.LE, ink_of(fill) + 48);

		var on_purple = pill_of(repository, view, "refs/heads/side", purple, width, height);
		fill = pixel_at(on_purple, right_end(on_purple, middle) - 3, middle);
		ink_range(on_purple, middle, out darkest, out lightest);

		assert_true(close_to(fill, rgba_of(purple)));
		assert_cmpint(lightest, CompareOperator.GT, ink_of(fill) + 48);
		assert_cmpint(darkest, CompareOperator.GE, ink_of(fill) - 48);

		var on_sky = pill_of(repository, view, "refs/heads/side", sky, width, height);
		fill = pixel_at(on_sky, right_end(on_sky, middle) - 3, middle);
		ink_range(on_sky, middle, out darkest, out lightest);

		assert_true(close_to(fill, rgba_of(sky)));
		assert_cmpint(lightest, CompareOperator.GT, ink_of(fill) + 48);

		var tag = pill_of(repository, view, "refs/tags/v1", light, width, height);

		assert_false(close_to(pixel_at(tag, right_end(tag, middle) - 3, middle), rgba_of(light)));

		var head = pill_of(repository, view, "refs/heads/master", light, width, height);
		fill = pixel_at(head, right_end(head, middle) - 3, middle);
		ink_range(head, middle, out darkest, out lightest);

		assert_true(close_to(fill, rgba_of(light)));
		assert_cmpint(darkest, CompareOperator.LT, ink_of(fill) - 48);

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_checked_out_colour_is_the_blue_of_a_branch()
{
	application();

	var context = new Gtk.TreeView().get_style_context();

	assert_cmpstr(rgba_of(Gitg.Color.head()).to_string(), CompareOperator.EQ, kind_fill(context, "branch").to_string());
}

private static void test_the_checked_out_label_has_a_pointed_end()
{
	try
	{
		application();

		var repo = Repo.create();
		repo.commit("first");
		repo.branch("side");

		var repository = Gitrlf.Repository.open(Gitrlf.Application.discover_repository(repo.path));
		var view = new Gtk.TreeView();
		var width = 120;
		var height = 23;

		var lane = lane_colour(0);
		var head = pill_of(repository, view, "refs/heads/master", lane, width, height);
		var other = pill_of(repository, view, "refs/heads/side", lane, width, height);

		assert_cmpint(pixel_at(head, 5, 4)[3], CompareOperator.EQ, 0);
		assert_cmpint(pixel_at(other, 5, 4)[3], CompareOperator.GT, 0);

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_checked_out_label_offers_no_hide_line()
{
	try
	{
		var repo = Repo.create();
		repo.stacked();

		var window = opened(repo, {"refs/heads/master", "refs/heads/pipeline", "refs/heads/readme", "refs/heads/solver", "refs/heads/tools"});

		right_click(window, 0, 0, label_x(window, 0, "master"));

		assert_nonnull(menu_item("Copy name"));
		assert_null(menu_item("Hide line"));

		((Gtk.Menu)menu_item("Copy name").get_parent()).popdown();
		settle(100);
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_checked_out_label_text_starts_after_the_slope()
{
	try
	{
		application();

		var repo = Repo.create();
		repo.commit("first");
		repo.branch("side");

		var view = new Gtk.TreeView();
		var name = "refs/heads/side";
		var lane = lane_colour(0);
		var width = 120;
		var height = 23;
		var middle = height / 2;

		var before = Gitrlf.Repository.open(Gitrlf.Application.discover_repository(repo.path));
		var plain = pill_of(before, view, name, lane, width, height);

		repo.checkout("side");

		var after = Gitrlf.Repository.open(Gitrlf.Application.discover_repository(repo.path));
		var head = pill_of(after, view, name, lane, width, height);

		var slope = slope_end(head, middle);
		var text = ink_start(head, middle);

		assert_cmpint(text, CompareOperator.GE, slope);
		assert_cmpint(text - slope, CompareOperator.LT, ink_start(plain, middle) - left_end(plain, middle));

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_commit_menu_browses_no_files_for_several_picks()
{
	try
	{
		var repo = picks_repo();
		var window = opened(repo, {"refs/heads/master"});

		click_row(window, row_of(window, "third"));
		click_row_holding(window, row_of(window, "second"), "shift");
		right_click(window, row_of(window, "second"), 1, 10);
		settle(500);

		var item = menu_item("Open diff in difftool");

		assert_nonnull(item);
		assert_null(menu_item("Browse files at this commit"));
		((Gtk.Menu)item.get_parent()).popdown();

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_commit_menu_browses_the_files_of_its_commit()
{
	try
	{
		var repo = Repo.create();
		var record = record_file_manager(repo);

		repo.commit("kept", "a");

		var changed = repo.commit("changed", "b");
		var window = opened(repo, {"refs/heads/master"});

		right_click(window, row_of(window, "changed"), 1, 10);
		settle(500);

		var item = menu_item("Browse files at this commit");

		assert_nonnull(item);
		item.activate();
		((Gtk.Menu)item.get_parent()).popdown();

		var lines = read_record(record).split("\n", 2);
		var folder = File.new_for_path(lines[0]);

		assert_cmpstr(folder.get_basename(), CompareOperator.EQ,
		              changed.substring(0, 7));
		assert_cmpstr(lines[1], CompareOperator.EQ, "a:kept\nb:changed\n");

		window.destroy();
		Process.spawn_command_line_sync(
			"chmod -R u+w '%s'".printf(folder.get_parent().get_path()));
		Process.spawn_command_line_sync(
			"rm -rf '%s'".printf(folder.get_parent().get_path()));
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_commit_menu_fits_the_merge_item()
{
	try
	{
		var repo = Repo.create();
		repo.branched();
		repo.git({"checkout", "--quiet", "-b",
		          "feature/reflector-localization-mash", "master"});

		var window = opened(repo, {"refs/heads/feature/reflector-localization-mash",
		                           "refs/heads/feature/scan"});

		right_click(window, row_of(window, "fix one"), 0, 10);
		settle(500);

		var item = menu_item_starting("Merged into");

		assert_fits_its_menu(item);

		((Gtk.Menu)item.get_parent()).popdown();
		settle(100);
		right_click(window, row_of(window, "feature one"), 0, 10);
		settle(500);

		var menu = copy_item().get_parent().get_toplevel();
		int minimum;
		int natural;

		menu.get_preferred_height(out minimum, out natural);

		assert_cmpint(menu.get_allocated_height(), CompareOperator.EQ, natural);

		((Gtk.Menu)copy_item().get_parent()).popdown();
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_commit_menu_leaves_out_the_rows_between_picks()
{
	try
	{
		var repo = picks_repo();
		var first = repo.git({"rev-parse", "HEAD~3"}).substring(0, 7);
		var window = opened(repo, {"refs/heads/master"});

		click_row(window, row_of(window, "fourth"));
		click_row_holding(window, row_of(window, "second"), "ctrl");

		assert_cmpstr(picked(window), CompareOperator.EQ, "fourth,second");
		assert_cmpstr(diff_tool_record(repo, window,
		                               row_of(window, "second")),
		              CompareOperator.EQ,
		              "%s\na:first\n--\npicks\na:first\na:fourth\na:second\n"
		              .printf(first));

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_commit_menu_lists_the_branches_and_tags_with_it()
{
	try
	{
		var repo = Repo.create();
		repo.branched();

		var window = opened(repo, {"refs/heads/master"});

		right_click(window, row_of(window, "base one"), 1, 10);

		var item = menu_item("Branches and tags with this commit");

		assert_nonnull(item);
		assert_cmpstr(submenu_labels(item), CompareOperator.EQ, "feature/scan,fix/stamp,*master,origin/master,v1");

		foreach (var child in ((Gtk.Menu)item.submenu).get_children())
		{
			if (((Gtk.MenuItem)child).label == "fix/stamp")
			{
				((Gtk.MenuItem)child).activate();
			}
		}

		((Gtk.Menu)item.get_parent()).popdown();
		settle(300);

		assert_true(window.history.ticks.contains("refs/heads/fix/stamp"));

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_commit_menu_names_the_first_tag()
{
	try
	{
		var repo = Repo.create();
		repo.branched();

		var window = opened(repo, {"refs/heads/master"});

		right_click(window, row_of(window, "base one"), 1, 10);
		settle(500);

		var item = menu_item_starting("First tag with this commit");

		assert_cmpstr(item.label, CompareOperator.EQ, "First tag with this commit: v1");
		assert_true(item.sensitive);

		item.activate();
		((Gtk.Menu)item.get_parent()).popdown();
		settle(300);

		assert_true(window.history.ticks.contains("refs/tags/v1"));
		assert_cmpstr(window.history.selected.get_subject(), CompareOperator.EQ, "base two");

		right_click(window, row_of(window, "master four"), 1, 10);
		settle(500);
		item = menu_item_starting("No tag holds");

		assert_cmpstr(item.label, CompareOperator.EQ, "No tag holds this commit yet");
		assert_false(item.sensitive);

		((Gtk.Menu)item.get_parent()).popdown();
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_commit_menu_names_the_merge_that_brought_it_in()
{
	try
	{
		var repo = Repo.create();
		repo.branched();

		var window = opened(repo, {"refs/heads/master", "refs/heads/fix/stamp", "refs/heads/feature/scan"});
		var merge = repo.git({"rev-parse", "--short", "master~1"}).strip();

		right_click(window, row_of(window, "fix one"), 1, 10);
		settle(500);

		var item = menu_item_starting("Merged into");

		assert_cmpstr(item.label, CompareOperator.EQ, "Merged into master by %s".printf(merge));

		item.activate();
		((Gtk.Menu)item.get_parent()).popdown();
		settle(300);

		assert_cmpstr(window.history.selected.get_subject(), CompareOperator.EQ, "Merge branch 'fix/stamp'");

		right_click(window, row_of(window, "master three"), 1, 10);
		settle(500);
		item = menu_item_starting("Made on");

		assert_cmpstr(item.label, CompareOperator.EQ, "Made on master");
		assert_false(item.sensitive);

		((Gtk.Menu)item.get_parent()).popdown();
		settle(100);
		right_click(window, row_of(window, "feature one"), 1, 10);
		settle(500);

		assert_null(menu_item_starting("Merged into"));
		assert_null(menu_item_starting("Made on"));

		((Gtk.Menu)copy_item().get_parent()).popdown();
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_commit_menu_offers_the_diff_only_on_hidden_picks()
{
	try
	{
		var repo = picks_repo();
		var window = opened(repo, {"refs/heads/master"});

		click_row(window, row_of(window, "third"));
		click_row_holding(window, row_of(window, "second"), "shift");
		right_click(window, row_of(window, "fourth"), 1, 10);

		assert_nonnull(copy_item());
		assert_null(menu_item("Show diff"));
		((Gtk.Menu)copy_item().get_parent()).popdown();
		settle(100);

		click_row(window, row_of(window, "second"), 2);
		assert_true(details_shown(window));
		right_click(window, row_of(window, "second"), 1, 10);

		assert_nonnull(copy_item());
		assert_null(menu_item("Show diff"));
		((Gtk.Menu)copy_item().get_parent()).popdown();
		settle(100);

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_commit_menu_opens_in_the_diff_tool_of_git()
{
	try
	{
		var repo = Repo.create();
		var record = record_diff_tool(
			repo, "cd \"$LOCAL\" && find . -type f && cat a; echo --; "
			+ "cd \"$REMOTE\" && find . -type f && cat a");

		repo.commit("first", "a");
		repo.commit("second", "a");

		var window = opened(repo, {"refs/heads/master"});

		right_click(window, row_of(window, "second"), 1, 10);
		settle(500);

		var item = menu_item("Open diff in difftool");

		assert_nonnull(item);
		item.activate();
		((Gtk.Menu)item.get_parent()).popdown();

		assert_cmpstr(read_record(record), CompareOperator.EQ,
		              "./a\nfirst\n--\n./a\nfirst\nsecond\n");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_commit_menu_opens_on_every_column()
{
	try
	{
		var repo = Repo.create();
		repo.commit("first");
		repo.commit("second");

		var window = opened(repo, {"refs/heads/master"});
		var view = window.history.paned.commit_list_view;
		int width;
		int height;

		window.get_size(out width, out height);
		window.resize(1200, 800);
		settle(300);

		for (var column = 0; column < (int)view.get_n_columns(); column++)
		{
			right_click(window, 1, column, 10);

			var item = copy_item();

			assert_nonnull(item);
			assert_cmpstr(item.label, CompareOperator.EQ, "Copy hash");
			assert_nonnull(menu_item("Branches and tags with this commit"));

			((Gtk.Menu)item.get_parent()).popdown();
			settle(100);
		}

		assert_cmpstr(window.history.selected.get_subject(), CompareOperator.EQ, "second");

		window.resize(width, height);
		settle(300);
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_commit_menu_opens_one_commit_when_no_store_can_be_made()
{
	try
	{
		var repo = picks_repo();
		var first = repo.git({"rev-parse", "HEAD~3"}).substring(0, 7);
		var second = repo.git({"rev-parse", "HEAD~2"}).substring(0, 7);
		var folder = Gitrlf.Squash.folder().get_path();
		var window = opened(repo, {"refs/heads/master"});

		DirUtils.create_with_parents(folder, 0700);
		FileUtils.chmod(folder, 0500);

		var record = diff_tool_record(repo, window, row_of(window, "second"));

		FileUtils.chmod(folder, 0700);
		assert_cmpstr(record, CompareOperator.EQ,
		              "%s\na:first\n--\n%s\na:first\na:second\n"
		              .printf(first, second));

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_commit_menu_opens_several_picks_as_one_diff()
{
	try
	{
		var repo = picks_repo();
		var first = repo.git({"rev-parse", "HEAD~3"}).substring(0, 7);
		var window = opened(repo, {"refs/heads/master"});

		click_row(window, row_of(window, "third"));
		click_row_holding(window, row_of(window, "second"), "shift");

		assert_cmpstr(picked(window), CompareOperator.EQ, "third,second");
		assert_cmpstr(diff_tool_record(repo, window,
		                               row_of(window, "second")),
		              CompareOperator.EQ,
		              "%s\na:first\n--\npicks\na:first\na:second\nb:third\n"
		              .printf(first));

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_commit_menu_outside_the_picks_opens_its_commit()
{
	try
	{
		var repo = picks_repo();
		var third = repo.git({"rev-parse", "HEAD~1"}).substring(0, 7);
		var fourth = repo.git({"rev-parse", "HEAD"}).substring(0, 7);
		var window = opened(repo, {"refs/heads/master"});

		click_row(window, row_of(window, "third"));
		click_row_holding(window, row_of(window, "second"), "shift");

		assert_cmpstr(diff_tool_record(repo, window,
		                               row_of(window, "fourth")),
		              CompareOperator.EQ,
		              "%s\na:first\na:second\n--\n%s\n"
		              .printf(third, fourth)
		              + "a:first\na:fourth\na:second\n");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_commit_menu_reports_a_difftool_that_fails()
{
	try
	{
		var repo = picks_repo();
		var folder = Gitrlf.Squash.folder().get_path();
		var window = opened(repo, {"refs/heads/master"});
		string? error = null;

		window.history.show_error.connect((primary, secondary) => {
			error = primary;
		});
		click_row(window, row_of(window, "third"));
		click_row_holding(window, row_of(window, "second"), "shift");
		DirUtils.create_with_parents(folder, 0700);
		FileUtils.chmod(folder, 0500);
		right_click(window, row_of(window, "second"), 1, 10);

		var item = menu_item("Open diff in difftool");

		item.activate();
		((Gtk.Menu)item.get_parent()).popdown();
		settle(500);
		FileUtils.chmod(folder, 0700);

		assert_cmpstr(error, CompareOperator.EQ, "Could not open the difftool");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_commit_menu_shows_the_diff_of_the_picks()
{
	try
	{
		var repo = picks_repo();
		var window = opened(repo, {"refs/heads/master"});

		click_row(window, row_of(window, "third"));
		click_row_holding(window, row_of(window, "second"), "shift");
		assert_false(details_shown(window));

		right_click(window, row_of(window, "second"), 1, 10);

		var item = menu_item("Show diff");

		assert_nonnull(item);
		item.activate();
		((Gtk.Menu)item.get_parent()).popdown();
		settle(300);

		var text = window.history.diff_view.message_view.buffer.text;

		assert_true(details_shown(window));
		assert_cmpstr(picked(window), CompareOperator.EQ, "third,second");
		assert_true(text.has_prefix("2 commits\n"));

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_commit_menu_widens_for_a_long_first_tag()
{
	try
	{
		var repo = Repo.create();
		repo.branched();
		repo.git({"tag", "backup/reflector-localization-mash", "master~4"});

		var window = opened(repo, {"refs/heads/master"});

		right_click(window, row_of(window, "base one"), 1, 10);
		settle(500);

		var item = menu_item_starting("First tag with this commit:");

		assert_fits_its_menu(item);

		((Gtk.Menu)item.get_parent()).popdown();
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_hidden_line_note_has_a_warm_background()
{
	try
	{
		var repo = Repo.create();
		repo.stacked();

		var window = opened(repo, {"refs/heads/master", "refs/heads/pipeline", "refs/heads/readme", "refs/heads/solver", "refs/heads/tools"});
		var note = window.history.paned.hidden_note;

		hide_line(window, "tools");

		var surface = drawn(note);
		var pixel = pixel_at(surface, 2, surface.get_height() / 2);

		assert_cmpint(pixel[2], CompareOperator.GT, 200);
		assert_cmpint(pixel[2], CompareOperator.GT, pixel[1]);
		assert_cmpint(pixel[0], CompareOperator.LT, 120);

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_last_column_edge_stays_at_the_list_edge()
{
	try
	{
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.history");
		var sizes = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.window");
		var repo = Repo.create();

		repo.commit("first");
		settings.reset("column-widths");
		sizes.set_value("size", new Variant("(ii)", 1180, 600));

		var window = opened(repo, {"refs/heads/master"});
		var paned = window.history.paned;

		settle(400);

		var subject = paned.column_subject.width;
		var date = paned.column_date.width;

		drag_last_edge(window, 4, -40);

		assert_cmpint(paned.column_date.width, CompareOperator.EQ, date);
		assert_cmpint(paned.column_subject.width, CompareOperator.EQ, subject);
		assert_last_column_fills(window);

		settings.reset("column-widths");
		sizes.reset("size");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_last_shown_column_edge_stays_when_the_last_column_is_hidden()
{
	try
	{
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.history");
		var sizes = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.window");
		var repo = Repo.create();

		repo.commit("first");
		settings.reset("column-widths");
		settings.reset("hidden-columns");
		sizes.set_value("size", new Variant("(ii)", 1180, 600));

		var window = opened(repo, {"refs/heads/master"});
		var paned = window.history.paned;

		settle(400);
		paned.column_date.visible = false;
		settle(400);

		var subject = paned.column_subject.width;
		var author = paned.column_author.width;

		drag_last_edge(window, 3, -40);

		assert_cmpint(paned.column_author.width, CompareOperator.EQ, author);
		assert_cmpint(paned.column_subject.width, CompareOperator.EQ, subject);
		assert_cmpint(paned.column_author.x_offset + author, CompareOperator.EQ,
		              paned.commit_list_view.get_allocated_width());

		paned.column_date.visible = true;
		settle(400);

		var shown = paned.column_author.width;
		var date = paned.column_date.width;

		drag_edge(window, 3, -40);

		assert_cmpint(paned.column_author.width, CompareOperator.EQ, shown - 40);
		assert_cmpint(paned.column_date.width, CompareOperator.EQ, date + 40);

		settings.reset("column-widths");
		settings.reset("hidden-columns");
		sizes.reset("size");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_last_row_scrolls_into_view_under_the_titles()
{
	try
	{
		var repo = side_branch();
		var window = opened(repo, {"refs/heads/master"});
		var view = window.history.paned.commit_list_view;
		var scroll = window.history.paned.scrolled_window_commit_list.vadjustment;
		Gdk.Rectangle visible;
		Gdk.Rectangle last;

		settle(400);
		scroll.value = scroll.upper - scroll.page_size;
		settle(400);

		view.get_visible_rect(out visible);
		view.get_background_area(new Gtk.TreePath.from_indices(window.history.rows().length - 1), null, out last);

		assert_cmpint(last.y + last.height, CompareOperator.LE, visible.height);

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_ref_menu_goes_to_where_two_refs_split()
{
	try
	{
		var repo = Repo.create();
		repo.branched();

		var window = opened(repo, {"refs/heads/master", "refs/heads/feature/scan", "refs/heads/fix/stamp", "refs/remotes/origin/master"});
		var expected = new string[0];

		foreach (var child in window.history.paned.refs_list.get_children())
		{
			var candidate = child as Gitrlf.RefsRow;

			if (candidate != null && candidate.ticked && candidate.reference.short_name != "feature/scan")
			{
				expected += candidate.reference.short_name;
			}
		}

		click_widget(row(window.history.paned.refs_list, "feature/scan"), 3);
		settle(300);

		var item = menu_item("Go to where it splits from");

		assert_nonnull(item);
		assert_cmpstr(submenu_labels(item), CompareOperator.EQ, string.joinv(",", expected));
		assert_true("master" in expected);
		assert_false("v1" in expected);

		((Gtk.Menu)item.get_parent()).popdown();
		settle(100);
		choose_split(window, "feature/scan", "master");

		assert_cmpstr(window.history.selected.get_subject(), CompareOperator.EQ, "base two");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_row_under_the_pointer_is_tinted_before_it_is_picked()
{
	try
	{
		var repo = Repo.create();
		commit_two_files(repo, "first");
		commit_two_files(repo, "second");

		var window = opened(repo, {"refs/heads/master"});

		point_at(0, 0);
		settle(300);
		assert_cmpstr(lit_rows(window), CompareOperator.EQ, "");

		point_at_row(window, 0);
		assert_cmpstr(lit_rows(window), CompareOperator.EQ, "second");

		var tinted = row_strip(window, 0, 0, 40);

		click_row(window, 0);
		assert_cmpstr(row_strip(window, 0, 0, 40), CompareOperator.NE, tinted);

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_search_bars_meet_without_a_border()
{
	try
	{
		var repo = Repo.create();
		repo.commit("first");
		repo.commit("second");

		var window = opened(repo, {"refs/heads/master"});
		var history = window.history;
		var list_bar = (Gtk.SearchBar)history.search_field.get_ancestor(typeof(Gtk.SearchBar));
		int bar_y;
		int close_y;
		int x;

		history.search_visible = true;
		history.paned.details_visible = true;
		settle(300);
		history.paned.details_only = true;
		history.find_bar.search_mode_enabled = true;
		settle(600);

		var close = close_button(list_bar, history.search_field);

		list_bar.translate_coordinates(window, 0, 0, out x, out bar_y);
		close.translate_coordinates(window, 0, 0, out x, out close_y);

		assert_cmpint(close_y + close.get_allocated_height() + line(close).bottom, CompareOperator.EQ, bar_y + list_bar.get_allocated_height());

		close = close_button(history.find_bar, history.find_bar.field);

		history.find_bar.translate_coordinates(window, 0, 0, out x, out bar_y);
		close.translate_coordinates(window, 0, 0, out x, out close_y);

		assert_cmpint(close_y, CompareOperator.EQ, bar_y + line(close).top);

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_subject_edge_follows_the_pointer_in_a_list_too_narrow_for_the_columns()
{
	try
	{
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.history");
		var repo = Repo.create();

		repo.commit("first");
		settings.reset("column-widths");

		var window = opened(repo, {"refs/heads/master"});
		var paned = window.history.paned;

		settle(400);

		var subject = paned.column_subject.width;
		var lines = paned.column_lines.width;

		assert_true(scrolls_sideways(window));

		drag_subject_edge(window, 40);

		assert_cmpint(paned.column_subject.width, CompareOperator.EQ, subject + 40);
		assert_cmpint(paned.column_lines.width, CompareOperator.EQ, lines);

		settings.reset("column-widths");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_subject_edge_slides_the_columns_after_it()
{
	try
	{
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.history");
		var sizes = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.window");
		var repo = Repo.create();

		repo.commit("first");
		settings.reset("column-widths");
		sizes.set_value("size", new Variant("(ii)", 1180, 600));

		var window = opened(repo, {"refs/heads/master"});
		var paned = window.history.paned;

		settle(400);

		var subject = paned.column_subject.width;
		var lines = paned.column_lines.width;
		var hash = paned.column_hash.x_offset;

		drag_subject_edge(window, 40);

		assert_cmpint(paned.column_subject.width, CompareOperator.EQ, subject + 40);
		assert_cmpint(paned.column_lines.width, CompareOperator.EQ, lines);
		assert_cmpint(paned.column_hash.x_offset, CompareOperator.EQ, hash + 40);

		settings.reset("column-widths");
		sizes.reset("size");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_subject_ends_in_an_ellipsis_inside_its_column()
{
	try
	{
		var repo = Repo.create();

		repo.commit(string.nfill(200, 'w'));

		var window = opened(repo, {"refs/heads/master"});
		var paned = window.history.paned;
		var view = paned.commit_list_view;
		var cell = paned.renderer_subject;
		var surface = new Cairo.RecordingSurface(Cairo.Content.COLOR_ALPHA,
		                                         null);
		Gdk.Rectangle row;
		Gtk.TreeIter iter;
		double x;
		double y;
		double width;
		double height;

		settle(300);
		assert_true(view.model.get_iter_first(out iter));
		view.get_background_area(view.model.get_path(iter),
		                         paned.column_subject, out row);
		paned.column_subject.cell_set_cell_data(view.model, iter, false,
		                                        false);

		var area = Gdk.Rectangle() {
			x = 0, y = 0, width = 200, height = row.height
		};

		cell.render(new Cairo.Context(surface), view, area, area, 0);
		surface.ink_extents(out x, out y, out width, out height);

		assert_cmpfloat(x + width, CompareOperator.LE,
		                area.width - cell.xpad);

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_narrower_window_scrolls_the_columns_sideways()
{
	try
	{
		var settings = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.history");
		var sizes = new Settings(Gitrlf.Config.APPLICATION_ID + ".state.window");
		var repo = Repo.create();

		repo.commit("first");
		settings.reset("column-widths");
		sizes.set_value("size", new Variant("(ii)", 1180, 600));

		var window = opened(repo, {"refs/heads/master"});
		var paned = window.history.paned;

		settle(400);

		var subject = paned.column_subject.width;

		window.resize(900, 600);
		settle(400);

		assert_cmpint(paned.column_subject.width, CompareOperator.EQ, subject);
		assert_true(scrolls_sideways(window));

		settings.reset("column-widths");
		sizes.reset("size");
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_title_menu_keeps_the_last_column_shown()
{
	try
	{
		var repo = Repo.create();

		repo.commit("first");

		var window = opened(repo, {"refs/heads/master"});
		var view = window.history.paned.commit_list_view;
		var titles = window.history.paned.titles;

		for (var i = 1; i < view.get_n_columns(); i++)
		{
			view.get_column(i).visible = false;
		}

		settle(400);
		click_widget(titles.get_column(0).get_button(), Gdk.BUTTON_SECONDARY);
		settle(300);

		var item = menu_item("Subject");

		assert_false(item.sensitive);
		assert_true(menu_item("Lines").sensitive);

		((Gtk.Menu)item.get_parent()).popdown();
		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_titles_show_when_the_list_is_wider_than_its_columns()
{
	try
	{
		var repo = Repo.create();

		repo.commit("first");

		var window = opened(repo, {"refs/heads/master"});
		var titles = window.history.paned.titles;
		var view = window.history.paned.commit_list_view;
		var columns = 0;

		window.history.paned.column_subject.visible = false;
		window.resize(1180, 600);
		settle(800);

		foreach (var column in view.get_columns())
		{
			columns += column.visible ? column.fixed_width : 0;
		}

		assert_cmpint(titles.get_allocated_width(), CompareOperator.GT, columns);
		assert_cmpint(screen_ink(titles), CompareOperator.GT, 0);

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_titles_sit_above_the_changes_rows_in_line_with_the_columns()
{
	try
	{
		var repo = changes_repo();
		var window = opened(repo, {"refs/heads/master"});
		var paned = window.history.paned;
		var titles = paned.titles;
		int list_y;
		int titles_y;
		int unstaged_y;

		settle(400);
		paned.scrolled_window_commit_list.translate_coordinates(window, 0, 0, null, out list_y);
		titles.translate_coordinates(window, 0, 0, null, out titles_y);
		paned.unstaged_row.translate_coordinates(window, 0, 0, null, out unstaged_y);

		assert_cmpint(titles_y, CompareOperator.EQ, list_y);
		assert_cmpint(unstaged_y, CompareOperator.EQ, titles_y + titles.get_allocated_height());
		assert_titles_in_line(window);

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_tick_at_the_very_top_stays_at_the_top()
{
	try
	{
		var repo = side_branch();
		var window = opened(repo, {"refs/heads/master"});

		assert_cmpstr(top_row(window), CompareOperator.EQ, "tail 9 0");

		check_of(window, "newer").clicked();
		settle(100);
		assert_cmpstr(top_row(window), CompareOperator.EQ, "newer 2 0");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_tick_keeps_the_top_row_in_place()
{
	try
	{
		var repo = side_branch();
		var window = opened(repo, {"refs/heads/master"});

		scroll_to_row(window, "base 30", 10);
		settle(100);
		assert_cmpstr(top_row(window), CompareOperator.EQ, "base 30 -10");

		ulong handler;
		var tops = painted(window, out handler);

		check_of(window, "side").clicked();
		settle(100);
		window.history.paned.commit_list_view.get_frame_clock().disconnect(handler);

		assert_true(window.history.ticks.contains("refs/heads/side"));
		assert_cmpstr(top_row(window), CompareOperator.EQ, "base 30 -10");
		assert_false(tops.is_empty);

		foreach (var top in tops)
		{
			assert_cmpstr(top, CompareOperator.EQ, "base 30 -10");
		}

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_ticks_given_at_the_start_are_not_kept()
{
	try
	{
		var repo = Repo.create();
		repo.branched();

		var first = opened(repo, {"refs/heads/fix/stamp", "refs/tags/v1"});
		first.close();
		drain();

		assert_false(ticks_file(repo).query_exists());

		var second = new Gitrlf.Window(application());
		second.open_repository(Gitrlf.Application.discover_repository(repo.path));
		second.show();
		drain();

		var ticked = new Gee.ArrayList<string>();
		ticked.add_all(second.history.ticks);
		ticked.sort();

		assert_cmpstr(string.joinv(",", ticked.to_array()), CompareOperator.EQ, "refs/heads/feature/scan,refs/heads/fix/stamp,refs/heads/master,refs/remotes/origin/master,refs/tags/v1");

		second.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_two_quick_ticks_keep_the_top_row()
{
	try
	{
		var repo = side_branch();
		var window = opened(repo, {"refs/heads/master"});

		scroll_to_row(window, "base 30", 10);
		settle(100);

		check_of(window, "side").clicked();
		check_of(window, "newer").clicked();
		settle(100);

		assert_cmpstr(top_row(window), CompareOperator.EQ, "base 30 -10");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_two_refs_that_share_no_commit_say_so()
{
	try
	{
		var repo = Repo.create();
		repo.commit("first");
		repo.git({"checkout", "--quiet", "--orphan", "lonely"});
		repo.git({"rm", "--quiet", "-rf", "."});
		repo.commit("alone", "other");
		repo.checkout("master");

		var window = opened(repo, {"refs/heads/master", "refs/heads/lonely"});

		choose_split(window, "lonely", "master");

		assert_cmpstr(window.history.hidden_text, CompareOperator.EQ, "lonely and master share no commit.");

		foreach (var widget in find_all(window.history.widget, typeof(Gtk.Button)))
		{
			if (((Gtk.Button)widget).label == "Show every commit")
			{
				assert_false(widget.get_mapped());
			}
		}

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_untick_of_the_top_row_puts_the_next_shown_row_at_the_top()
{
	try
	{
		var repo = side_branch();
		var window = opened(repo, {"refs/heads/master", "refs/heads/side"});

		scroll_to_row(window, "side 5", 10);
		settle(100);
		assert_cmpstr(top_row(window), CompareOperator.EQ, "side 5 -10");

		ulong handler;
		var tops = painted(window, out handler);

		check_of(window, "side").clicked();
		settle(100);
		window.history.paned.commit_list_view.get_frame_clock().disconnect(handler);

		assert_false(window.history.ticks.contains("refs/heads/side"));
		assert_cmpstr(top_row(window), CompareOperator.EQ, "base 49 0");
		assert_false(tops.is_empty);

		foreach (var top in tops)
		{
			assert_cmpstr(top, CompareOperator.EQ, "base 49 0");
		}

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_where_two_refs_split_can_be_hidden_by_the_filter()
{
	try
	{
		var repo = Repo.create();
		repo.branched();

		var window = opened(repo, {"refs/heads/master", "refs/heads/feature/scan"});
		var base_two = repo.git({"rev-parse", "--short", "v1"}).strip();

		window.history.only_matches = true;
		window.history.apply_filter("fix", false);
		settle(800);
		choose_split(window, "feature/scan", "master");

		assert_cmpstr(window.history.hidden_text, CompareOperator.EQ, "%s is where they split. The search hides it.".printf(base_two));

		lift_hidden(window);

		assert_cmpstr(window.history.selected.get_subject(), CompareOperator.EQ, "base two");
		assert_false(window.history.only_matches);
		assert_cmpstr(window.history.path_bar_text, CompareOperator.EQ, "Marked: commits that add or remove fix");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_window_jump_shows_the_tip_in_a_scrolled_list()
{
	try
	{
		var repo = side_branch();
		var window = opened(repo, {"refs/heads/master"});

		scroll_to_row(window, "base 30", 10);
		settle(100);

		window.history.jump("refs/heads/newer");
		settle(100);

		assert_cmpstr(window.history.selected.get_subject(), CompareOperator.EQ, "newer 2");
		assert_cmpstr(top_row(window), CompareOperator.EQ, "newer 2 0");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_window_jump_ticks_an_unticked_ref_and_selects_its_tip()
{
	try
	{
		var repo = Repo.create();
		repo.branched();

		var window = opened(repo, {"refs/heads/master"});
		window.history.jump("refs/heads/feature/scan");

		assert_true(window.history.ticks.contains("refs/heads/feature/scan"));
		assert_cmpstr(window.history.selected.get_subject(), CompareOperator.EQ, "feature one");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_window_labels_only_ticked_refs()
{
	try
	{
		var repo = Repo.create();
		repo.branched();

		var window = opened(repo, {"refs/heads/master"});
		var activity = window.history;

		assert_cmpstr(labels(activity, 0), CompareOperator.EQ, "master");
		assert_cmpstr(labels(activity, 1), CompareOperator.EQ, "");

		var ticks = activity.ticks;
		ticks.add("refs/remotes/origin/master");
		activity.set_ticks(ticks);

		assert_cmpstr(labels(activity, 1), CompareOperator.EQ, "origin/master");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_window_with_nothing_ticked_shows_the_empty_notice()
{
	try
	{
		var repo = Repo.create();
		repo.branched();

		var window = opened(repo, {"refs/heads/master"});
		window.history.set_ticks(new Gee.HashSet<string>());

		assert_cmpint(window.history.rows().length, CompareOperator.EQ, 0);
		assert_cmpstr(window.history.list_page, CompareOperator.EQ, "notice");
		assert_cmpstr(window.history.notice_text, CompareOperator.EQ, "Nothing is ticked. Tick a branch, a remote branch or a tag on the left.");

		window.destroy();
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void text_span(Gtk.TreeView view, Gtk.TreeIter iter,
                               Gtk.CellRendererText cell, out int left,
                               out int right)
{
	var column = view.get_column(1);
	Gdk.Rectangle row;
	int start;
	int width;

	view.get_cell_area(view.model.get_path(iter), column, out row);
	column.cell_get_position(cell, out start, out width);

	var room = Gdk.Rectangle() {
		x = row.x + start,
		y = row.y,
		width = width,
		height = row.height
	};
	var text = cell.get_aligned_area(view, 0, room);

	left = text.x + (int)cell.xpad;
	right = text.x + text.width - (int)cell.xpad;
}

private static int text_width(Gitrlf.Window window,
                              Gtk.TreeViewColumn column,
                              Gtk.CellRenderer cell)
{
	var view = window.history.paned.commit_list_view;
	int separator;
	int least;
	int natural;

	column.get_area().request_renderer(cell, Gtk.Orientation.HORIZONTAL,
	                                   view, -1, out least, out natural);
	view.style_get("horizontal-separator", out separator);

	return natural + separator;
}

private static string ticked_names(Gitrlf.Window window)
{
	var names = new Gee.ArrayList<string>();

	names.add_all(window.history.ticks);
	names.sort();

	return string.joinv(",", names.to_array());
}

private static File ticks_file(Repo repo)
{
	return repo.path.get_child(".git").get_child("git-tree-ticks");
}

private static string tint(Gtk.TreeView view, Gtk.TreeIter iter,
                           Gtk.CellRenderer cell)
{
	var column = view.get_column(1);
	var surface = new Cairo.ImageSurface(Cairo.Format.RGB24,
	                                     view.get_allocated_width(),
	                                     view.get_allocated_height());
	Gdk.Rectangle row;
	int start;
	int width;
	int x;
	int y;

	settle(100);
	view.scroll_to_cell(view.model.get_path(iter), column, false, 0, 0);
	settle(100);
	view.draw(new Cairo.Context(surface));
	surface.flush();
	view.get_cell_area(view.model.get_path(iter), column, out row);
	column.cell_get_position(cell, out start, out width);
	view.convert_bin_window_to_widget_coords(row.x + start, row.y, out x,
	                                         out y);

	return tint_in(surface, Gdk.Rectangle() {
		x = x, y = y, width = width, height = row.height
	}, view.get_style_context());
}

private static string tint_in(Cairo.ImageSurface surface, Gdk.Rectangle area,
                              Gtk.StyleContext style)
{
	var data = (uint8*)surface.get_data();
	var green = 0;
	var red = 0;
	Gdk.RGBA green_tint;
	Gdk.RGBA red_tint;

	style.lookup_color("chameleon3", out green_tint);
	style.lookup_color("scarletred3", out red_tint);

	for (var j = area.y; j < area.y + area.height; j++)
	{
		for (var i = area.x; i < area.x + area.width; i++)
		{
			var pixel = data + j * surface.get_stride() + i * 4;

			if (close_to(pixel, green_tint))
			{
				green++;
			}
			else if (close_to(pixel, red_tint))
			{
				red++;
			}
		}
	}

	if (green > 0 && red == 0)
	{
		return "green";
	}

	if (red > 0 && green == 0)
	{
		return "red";
	}

	return "green %d, red %d".printf(green, red);
}

private static Repo two_files() throws Error
{
	var repo = Repo.create();
	commit_two_files(repo, "two files");

	return repo;
}

}
