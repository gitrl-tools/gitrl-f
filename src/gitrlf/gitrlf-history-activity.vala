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
 */

namespace Gitrlf
{

public class HistoryActivity : Object, GitgExt.UIElement, GitgExt.Activity, GitgExt.Searchable
{
	private delegate void Finish() throws Error;

	private const int LINE_WIDEST = 9999;

	private History? d_all;
	private Ggit.OId[] d_beyond;
	private Gtk.Button d_beyond_button;
	private Cancellable? d_blame;
	private Gtk.Box d_box;
	private bool[] d_cases;
	private CopyMenu d_changes_menu;
	private Gitg.Repository? d_checked;
	private Cancellable? d_checking;
	private SearchChoice d_choice;
	private Gtk.CheckButton[] d_choice_boxes;
	private Gtk.RadioButton[] d_choice_buttons;
	private bool d_choosing;
	private Gee.Set<Ggit.OId> d_collapsed = History.id_set();
	private BranchColours? d_colours;
	private Ggit.Diff? d_combined;
	private string? d_combined_key;
	private Gitg.Commit[] d_combined_picks;
	private CopyMenu d_copy_menu;
	private bool d_details_queued;
	private Gitg.DiffView d_diff;
	private Gtk.GestureMultiPress d_file_press;
	private bool d_files_case;
	private bool d_files_regex;
	private DiffFindBar d_find_bar;
	private bool d_find_closed;
	private SearchQuery? d_find_query;
	private bool d_find_with_pane;
	private History? d_full;
	private SearchQuery d_query;
	private Gtk.Label d_match_count;
	private int[] d_matches;
	private HistoryPaned d_paned;
	private History? d_history;
	private double d_hold;
	private int d_hold_height;
	private bool d_ignore_case;
	private Ggit.OId? d_kept;
	private LineCounts? d_line_counts;
	private History? d_line_history;
	private string? d_line_label;
	private Cancellable? d_line_search;
	private string[] d_line_tints;
	private LineHistory? d_lines;
	private Ggit.OId? d_lines_commit;
	private string? d_lines_path;
	private SList<Gitg.Ref> d_labels;
	private HistoryModel d_model;
	private Cancellable? d_menu_search;
	private string d_narrow_key;
	private History? d_narrow_source;
	private History? d_narrowed;
	private Gtk.InfoBar d_hidden_bar;
	private Gee.List<Gee.Set<string>> d_hidden_lines = new Gee.ArrayList<Gee.Set<string>>();
	private Gtk.Label d_hidden_label;
	private Gtk.Widget d_lift_button;
	private Ggit.OId? d_hidden_target;
	private Gee.Map<Ggit.OId, Gee.List<string>>? d_names;
	private Gtk.ToggleButton d_only_matches;
	private ulong d_only_toggled;
	private string[] d_paths;
	private Gtk.GestureMultiPress d_press;
	private bool d_press_on_row;
	private bool d_press_on_shown;
	private string[]? d_reading;
	private int d_reads;
	private Gee.List<Ref> d_refs;
	private bool d_regex;
	private bool[] d_regexes;
	private bool d_remember;
	private Gitg.Repository? d_repository;
	private Gee.Map<Ggit.OId, Gee.List<Ggit.OId>> d_runs = History.id_map<Gee.List<Ggit.OId>>();
	private Cancellable? d_search;
	private Settings d_settings;
	private Gtk.SearchBar d_search_bar;
	private Gtk.SearchEntry d_search_entry;
	private SearchSwitches d_search_switches;
	private Squash? d_squash;
	private Ggit.Diff? d_staged;
	private string? d_staged_key;
	private string? d_staged_lines;
	private Settings d_state;
	private string? d_text;
	private Gee.Set<string> d_ticks;
	private string[] d_typed;
	private Ggit.OId? d_unfold_commit;
	private string? d_unfold_path;
	private Ggit.Diff? d_unstaged;
	private string? d_unstaged_key;
	private string? d_unstaged_lines;
	private string[] d_unticked;
	private bool d_waiting;

	public GitgExt.Application? application { owned get; construct set; }

	public Gitg.DiffView diff_view
	{
		get { return d_diff; }
	}

	public string description
	{
		owned get { return _("Show the history of the refs you tick"); }
	}

	public File? directory { get; set; }

	public string display_name
	{
		owned get { return _("History"); }
	}

	public DiffFindBar find_bar
	{
		get { return d_find_bar; }
	}

	public string hidden_text
	{
		owned get { return d_hidden_bar.visible ? d_hidden_label.get_text() : ""; }
	}

	public string id
	{
		owned get { return "/io/github/li9i/gitrlf/Activities/History"; }
	}

	public string list_page
	{
		owned get { return d_paned.stack_list.visible_child_name; }
	}

	public string notice_text
	{
		owned get { return d_paned.notice.get_text(); }
	}

	public bool only_matches
	{
		get { return d_only_matches.active; }
		set { d_only_matches.active = value; }
	}

	public HistoryPaned paned
	{
		get { return d_paned; }
	}

	public string path_bar_text
	{
		owned get { return d_paned.path_bar.visible ? d_paned.path_label.get_text() : ""; }
	}

	public Gitg.Repository? repository
	{
		get { return d_repository; }
	}

	public Gitg.Commit? selected
	{
		owned get
		{
			var picked = picks();

			return picked.length == 1 ? picked[0] : null;
		}
	}

	public bool search_available
	{
		get { return true; }
	}

	public SearchChoice search_choice
	{
		get { return d_choice; }
		set { choose(value); }
	}

	public Gtk.Entry? search_entry
	{
		set {}
	}

	public string search_count
	{
		owned get { return d_match_count.label; }
	}

	public Gtk.SearchEntry search_field
	{
		get { return d_search_entry; }
	}

	public string search_text
	{
		owned get { return d_search_entry.text; }
		set { d_search_entry.text = value; }
	}

	public bool search_visible
	{
		get { return d_search_bar.search_mode_enabled; }
		set { d_search_bar.search_mode_enabled = value; }
	}

	public string summary_text
	{
		owned get { return d_paned.summary.label; }
	}

	public Gee.Set<string> ticks
	{
		owned get
		{
			var copy = new Gee.HashSet<string>();
			copy.add_all(d_ticks);
			return copy;
		}
	}

	public Gtk.Widget? widget
	{
		owned get { return d_box; }
	}

	public signal void show_error(string primary, string secondary);

	static construct
	{
		Gitg.WordMarks.func = WordDiff.refine_flat;
	}

	construct
	{
		d_hold = -1;
		d_model = new HistoryModel();
		d_paths = new string[0];
		d_refs = new Gee.ArrayList<Ref>();
		d_ticks = new Gee.HashSet<string>();
		d_settings = new Settings(Config.APPLICATION_ID + ".preferences.history");
		d_state = new Settings(Config.APPLICATION_ID + ".state.history");
		LineColours.use(d_settings.get_string("line-colours"));

		d_beyond = new Ggit.OId[0];
		d_cases = { false, false, false };
		d_regexes = { false, false, false };
		d_typed = { "", "", "" };
		d_unticked = { "", "", "" };
		d_query = new SearchQuery("", false, false);
		d_matches = new int[0];
		d_narrow_key = "";

		d_paned = new HistoryPaned();
		d_paned.commit_list_view.model = d_model;
		d_paned.column_subject.set_cell_data_func(d_paned.renderer_subject, lanes_data_func);
		d_paned.column_author.set_cell_data_func(d_paned.renderer_author, author_data_func);
		d_paned.column_hash.set_cell_data_func(d_paned.renderer_hash, hash_data_func);

		var style = d_paned.commit_list_view.get_style_context();

		foreach (var name in new string[] { "chameleon3", "scarletred3" })
		{
			Gdk.RGBA tint;

			style.lookup_color(name, out tint);

			var red = (uint)Math.round(tint.red * 255);
			var green = (uint)Math.round(tint.green * 255);
			var blue = (uint)Math.round(tint.blue * 255);

			d_line_tints += "#%02x%02x%02x".printf(red, green, blue);
		}

		foreach (var cell in d_paned.column_lines.get_cells())
		{
			d_paned.column_lines.set_cell_data_func(cell, lines_data_func);
		}

		fit_lines_column();
		d_paned.watch_column_widths();

		d_paned.column_date.set_cell_data_func(d_paned.renderer_date, date_data_func);
		d_paned.commit_list_view.size_allocate.connect_after(fit_changes_rows);

		d_search_entry = new Gtk.SearchEntry();
		d_search_entry.width_chars = 20;
		d_search_entry.max_width_chars = 40;

		var choices = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0);
		Gtk.RadioButton? group = null;

		choices.get_style_context().add_class("linked");
		d_choice_boxes = new Gtk.CheckButton[0];
		d_choice_buttons = new Gtk.RadioButton[0];

		foreach (var choice in new SearchChoice[] { SearchChoice.MESSAGES, SearchChoice.LINES, SearchChoice.FILES })
		{
			var button = new Gtk.RadioButton.from_widget(group);
			var box = new Gtk.CheckButton();
			var row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 4);
			var picked = choice;

			group = group != null ? group : button;
			button.set_mode(false);
			button.get_style_context().remove_class(Gtk.STYLE_CLASS_RADIO);
			button.map.connect_after(() => box.get_event_window().raise());
			row.add(box);
			row.add(new Gtk.Label(choice == SearchChoice.MESSAGES ? _("Messages") : choice_name(choice)));
			button.add(row);
			button.toggled.connect(() => {
				if (button.active && !d_choosing)
				{
					choose(picked);
				}
			});
			box.toggled.connect(() => {
				if (!d_choosing)
				{
					d_unticked[picked] = box.active ? "" : d_typed[picked];
					switch_choice(picked, box.active);
				}
			});
			choices.add(button);
			d_choice_boxes += box;
			d_choice_buttons += button;
		}

		d_match_count = new Gtk.Label(null);
		d_match_count.width_chars = 15;
		d_match_count.xalign = 0;
		d_match_count.margin_start = 12;

		var after_field = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6);

		SearchKeys.attach(d_search_entry, after_field, go);
		d_search_switches = new SearchSwitches(after_field);
		d_search_switches.changed.connect(() => {
			if (d_choosing)
			{
				return;
			}

			d_cases[d_choice] = d_search_switches.match_case;
			d_regexes[d_choice] = d_search_switches.regex;
			show_choice();
			show_match_count();
		});

		d_only_matches = new Gtk.ToggleButton.with_label(_("Display matches only"));
		d_only_matches.tooltip_text = _("Hide the commits that do not match");
		d_only_matches.focus_on_click = false;
		d_only_toggled = d_only_matches.toggled.connect(() => {
			show_ticks();
			show_path_bar();
		});
		after_field.add(d_only_matches);
		after_field.add(d_match_count);

		d_beyond_button = new Gtk.Button.with_label(_("Tick and show"));
		d_beyond_button.tooltip_text = _("Tick a ref that holds the newest of them, and select it");
		d_beyond_button.no_show_all = true;
		d_beyond_button.clicked.connect(tick_and_show);
		after_field.add(d_beyond_button);

		var spacer = new BarSpacer(after_field, choices);
		var search_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6);
		search_box.add(spacer);
		search_box.add(choices);
		search_box.add(d_search_entry);
		search_box.add(after_field);

		d_search_bar = new Gtk.SearchBar();
		d_search_bar.show_close_button = true;
		BarEdge.drop(d_search_bar, Gtk.PositionType.BOTTOM);
		d_search_bar.add(new BarRow(search_box));
		d_search_bar.notify["search-mode-enabled"].connect(() => {
			spacer.active = d_search_bar.search_mode_enabled;
		});
		d_search_bar.notify["search-mode-enabled"].connect(() => {
			if (d_search_bar.search_mode_enabled)
			{
				d_search_entry.grab_focus();
				d_search_entry.select_region(0, -1);
			}
			else
			{
				d_paned.commit_list_view.grab_focus();
				lift_searches();
			}

			show_path_bar();
			notify_property("search-visible");
		});
		d_search_entry.changed.connect(() => {
			if (d_choosing)
			{
				return;
			}

			d_typed[d_choice] = d_search_entry.text;
			show_choice();
			show_match_count();
		});

		d_hidden_label = new Gtk.Label(null);
		d_hidden_label.xalign = 0;
		d_hidden_label.show();

		d_hidden_bar = new Gtk.InfoBar();
		d_hidden_bar.message_type = Gtk.MessageType.QUESTION;
		d_hidden_bar.show_close_button = true;
		d_hidden_bar.no_show_all = true;
		d_hidden_bar.get_content_area().add(d_hidden_label);
		d_lift_button = d_hidden_bar.add_button(_("Show every commit"), Gtk.ResponseType.ACCEPT);
		d_hidden_bar.response.connect((response) => {
			d_hidden_bar.hide();

			if (response == Gtk.ResponseType.ACCEPT && d_hidden_target != null)
			{
				reveal(d_hidden_target);
			}
		});

		d_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 0);
		d_box.add(d_search_bar);
		d_box.add(d_hidden_bar);
		d_box.add(d_paned);
		d_box.show_all();
		d_box.destroy.connect(stop_search);
		d_box.destroy.connect(drop_squash);
		d_box.destroy.connect(stop_checking);
		d_box.destroy.connect(stop_line_counts);

		d_press = new Gtk.GestureMultiPress(d_paned.commit_list_view);
		d_press.button = Gdk.BUTTON_PRIMARY;
		d_press.propagation_phase = Gtk.PropagationPhase.CAPTURE;
		d_press.pressed.connect((presses, x, y) => {
			int bin_x;
			int bin_y;
			Gtk.TreePath? path;

			d_paned.commit_list_view.convert_widget_to_bin_window_coords((int)x, (int)y, out bin_x, out bin_y);
			d_paned.commit_list_view.get_path_at_pos(bin_x, bin_y, out path, null, null, null);

			d_press_on_row = path != null;

			if (presses == 1)
			{
				var selection = d_paned.commit_list_view.get_selection();

				d_press_on_shown = d_paned.details_visible && path != null
				                   && selection.count_selected_rows() == 1
				                   && selection.path_is_selected(path)
				                   && !picking();
			}
		});
		d_press.released.connect((presses) => {
			if (!d_press_on_row)
			{
				return;
			}

			if (presses == 1 && d_press_on_shown)
			{
				set_details(false);
			}
			else if (presses == 1)
			{
				light_selection(true);
			}
			else if (presses == 2)
			{
				d_paned.details_visible = !d_press_on_shown;
			}
		});

		d_copy_menu = new CopyMenu(d_paned.commit_list_view);
		d_copy_menu.find.connect(fill_commit_menu);
		d_copy_menu.deactivate.connect(() => {
			if (d_menu_search != null)
			{
				d_menu_search.cancel();
				d_menu_search = null;
			}
		});

		d_changes_menu = new CopyMenu(d_paned.changes);
		d_changes_menu.find.connect(fill_changes_menu);

		d_paned.commit_list_view.has_tooltip = true;
		d_paned.commit_list_view.query_tooltip.connect(show_line_names);

		d_paned.commit_list_view.move_cursor.connect(() => {
			light_selection(true);
			return false;
		});

		d_paned.commit_list_view.row_activated.connect(() => {
			var event = Gtk.get_current_event();

			if (event != null && event.type != Gdk.EventType.KEY_PRESS)
			{
				return;
			}

			set_details(!d_paned.details_visible);
		});

		d_diff = new Gitg.DiffView();
		d_diff.vexpand = true;

		d_paned.notify["details-visible"].connect(() => {
			if (!d_paned.details_visible)
			{
				d_find_with_pane = true;
				d_find_bar.search_mode_enabled = false;
				d_find_with_pane = false;
			}

			if (d_paned.details_visible)
			{
				light_selection(true);
			}

			show_details();
			fill_find_bar(false);
		});

		d_diff.files_changed.connect(offer_file_items);
		d_diff.files_changed.connect(offer_line_history);
		d_diff.message_shown.connect(mark_message);

		d_find_bar = new DiffFindBar(d_diff);
		d_find_bar.notify["search-mode-enabled"].connect(() => {
			if (!d_find_bar.search_mode_enabled && !d_find_with_pane)
			{
				d_find_closed = true;
			}
		});
		d_paned.box_details.add(d_find_bar);

		foreach (var field in new Gtk.SearchEntry[] { d_search_entry, d_find_bar.field })
		{
			field.stop_search.connect(() => {
				escape();
			});
		}

		d_diff.show_all();
		d_paned.box_details.add(d_diff);
		d_paned.box_details.add(new DiffScrollBar(d_diff, d_find_bar));

		d_file_press = new Gtk.GestureMultiPress(d_diff);
		d_file_press.button = Gdk.BUTTON_PRIMARY;
		d_file_press.propagation_phase = Gtk.PropagationPhase.CAPTURE;
		d_file_press.released.connect(() => {
			var target = Gtk.get_event_widget(Gtk.get_current_event());

			Idle.add(() => {
				if (opens_files(target))
				{
					d_paned.details_only = true;
				}

				return false;
			});
		});

		var diff_settings = new Settings(Config.APPLICATION_ID + ".preferences.diff");

		diff_settings.bind("ignore-whitespace", d_diff, "ignore-whitespace", SettingsBindFlags.GET | SettingsBindFlags.SET);
		diff_settings.bind("changes-inline", d_diff, "changes-inline", SettingsBindFlags.GET | SettingsBindFlags.SET);
		diff_settings.bind("context-lines", d_diff, "context-lines", SettingsBindFlags.GET | SettingsBindFlags.SET);
		diff_settings.bind("tab-width", d_diff, "tab-width", SettingsBindFlags.GET | SettingsBindFlags.SET);
		diff_settings.bind("wrap", d_diff, "wrap-lines", SettingsBindFlags.GET | SettingsBindFlags.SET);

		var interface_settings = new Settings(Config.APPLICATION_ID + ".preferences.interface");

		interface_settings.bind("use-gravatar", d_diff, "use-gravatar", SettingsBindFlags.GET | SettingsBindFlags.SET);
		interface_settings.bind("enable-diff-highlighting", d_diff, "highlight", SettingsBindFlags.GET | SettingsBindFlags.SET);

		d_diff.options_changed.connect(() => {
			d_combined_key = null;

			if (d_diff.diff == d_combined && d_diff.get_mapped())
			{
				show_details();
			}
		});

		d_paned.commit_list_view.get_selection().changed.connect(() => {
			if (picks().length > 0)
			{
				d_kept = null;
				d_paned.changes.unselect_all();
			}

			queue_details();
			show_match_count();
		});
		d_paned.changes.row_selected.connect((row) => {
			if (row != null)
			{
				d_paned.commit_list_view.get_selection().unselect_all();
			}

			show_change_lines();
			queue_details();
		});
		d_paned.changes.row_activated.connect(() => {
			d_paned.details_visible = true;
		});
		d_paned.commit_list_view.size_allocate.connect_after((allocation) => {
			if (d_hold >= 0)
			{
				d_paned.commit_list_view.vadjustment.value = d_hold;
				d_hold = -1;
			}
		});

		d_paned.path_bar.response.connect((response) => {
			if (response == Gtk.ResponseType.CLOSE && d_lines != null)
			{
				lift_lines();
			}
			else if (response == Gtk.ResponseType.CLOSE)
			{
				lift_all();
			}
		});

		d_paned.refs_list.ticks_changed.connect(() => {
			set_ticks(d_paned.refs_list.ticks);
		});
		d_paned.refs_list.menu_opening.connect(add_show_line_item);
		d_paned.refs_list.menu_opening.connect(add_split_item);
		d_paned.hidden_note.activate_link.connect(() => {
			show_hidden_lines();
			return true;
		});
		d_paned.refs_list.ref_activated.connect((reference) => {
			jump(reference.name);
		});
		d_paned.filter.activate.connect(() => {
			d_paned.refs_list.filter_text = d_paned.filter.text;
		});
		d_paned.all_button.clicked.connect(() => {
			d_paned.refs_list.tick_all();
		});
		d_paned.none_button.clicked.connect(() => {
			d_paned.refs_list.tick_none();
		});

		d_settings.changed["topological-order"].connect(() => {
			refresh();
		});
		d_settings.changed["line-colours"].connect(() => {
			LineColours.use(d_settings.get_string("line-colours"));

			if (d_repository != null)
			{
				colour_branches();
			}

			show_ticks();
		});
		d_settings.changed["mainline-head"].connect(() => {
			show_ticks();
		});
		d_settings.changed["collapse-inactive-lanes"].connect(() => {
			show_ticks();
		});
		d_settings.changed["collapse-inactive-lanes-enabled"].connect(() => {
			show_ticks();
		});

		show_choice();
	}

	private void add_browse_item(Gitg.Commit commit)
	{
		var item = new Gtk.MenuItem.with_label(
			_("Browse files at this commit"));

		item.activate.connect(() => {
			try
			{
				var folder = CommitFiles.copy(d_repository, commit);

				Gtk.show_uri_on_window(d_paned.get_toplevel() as Gtk.Window,
				                       folder.get_uri(), Gdk.CURRENT_TIME);
			}
			catch (Error e)
			{
				show_error(_("Could not open the files"), e.message);
			}
		});
		item.show();
		d_copy_menu.add(item);
	}

	private void add_collapse_items(Ggit.OId commit)
	{
		if (d_runs.is_empty || searching())
		{
			return;
		}

		d_copy_menu.add_separator();

		if (d_runs.has_key(commit))
		{
			var count = d_runs[commit].size;
			var collapsed = commit in d_collapsed;
			var caption = collapsed ? ngettext("Expand %d commit", "Expand %d commits", count)
			                   : ngettext("Collapse %d commit", "Collapse %d commits", count);
			var item = new Gtk.MenuItem.with_label(caption.printf(count));

			item.activate.connect(() => {
				if (collapsed)
				{
					d_collapsed.remove(commit);
				}
				else
				{
					d_collapsed.add(commit);
				}

				fold_changed();
			});
			item.show();
			d_copy_menu.add(item);
		}

		var open = false;
		var shut = false;

		foreach (var tip in d_runs.keys)
		{
			open = open || !(tip in d_collapsed);
			shut = shut || tip in d_collapsed;
		}

		var all = new Gtk.MenuItem.with_label(_("Collapse all"));

		all.sensitive = open;
		all.activate.connect(() => {
			d_collapsed.add_all(d_runs.keys);
			fold_changed();
		});
		all.show();
		d_copy_menu.add(all);

		var none = new Gtk.MenuItem.with_label(_("Expand all"));

		none.sensitive = shut;
		none.activate.connect(() => {
			d_collapsed.remove_all(d_runs.keys);
			fold_changed();
		});
		none.show();
		d_copy_menu.add(none);
	}

	private void add_compare_item(owned Gitg.Commit[] picked)
	{
		var item = new Gtk.MenuItem.with_label(_("Open diff in difftool"));

		item.activate.connect(() => {
			if (picked.length == 1)
			{
				DiffTool.compare_commit.begin(
					d_repository, git_directory(), picked[0], (obj, res) =>
					finish_tool(() => DiffTool.compare_commit.end(res)));
			}
			else
			{
				DiffTool.compare_picks.begin(
					d_squash, git_directory(), picked, (obj, res) =>
					finish_tool(() => DiffTool.compare_picks.end(res)));
			}
		});
		item.show();
		d_copy_menu.add(item);
	}

	private void add_first_tag_item(Ggit.OId commit)
	{
		var item = new Gtk.MenuItem.with_label(_("First tag with this commit..."));
		var cancellable = menu_search();

		item.sensitive = false;
		item.show();
		d_copy_menu.add(item);

		History.git_async.begin(git_directory(), { "describe", "--contains", commit.to_string() }, null, cancellable, (obj, res) => {
			string[] records;

			try
			{
				records = History.git_async.end(res);
			}
			catch (Error e)
			{
				if (!cancellable.is_cancelled())
				{
					item.label = _("No tag holds this commit yet");
				}

				return;
			}

			if (cancellable.is_cancelled() || records.length == 0)
			{
				return;
			}

			var tag = records[0].split("~")[0].split("^")[0];

			item.label = _("First tag with this commit: %s").printf(tag);
			item.sensitive = true;
			item.activate.connect(() => jump("refs/tags/" + tag));
			d_copy_menu.fit();
		});
	}

	private void add_hide_item(Ggit.OId commit)
	{
		var history = shown_history();
		var mainline = History.mainline(d_repository, true);
		var names = new Gee.HashSet<string>();

		if (history == null)
		{
			return;
		}

		var line = history.line_of(rows(), commit, mainline.length > 0 ? mainline[0] : null);

		foreach (var reference in d_refs)
		{
			var start = history.start_of(reference.target);

			if (d_ticks.contains(reference.name) && start != null && start in line)
			{
				names.add(reference.name);
			}
		}

		if (names.is_empty)
		{
			return;
		}

		var item = new Gtk.MenuItem.with_label(_("Hide line"));

		item.activate.connect(() => hide_line(names));
		item.show();
		d_copy_menu.add_separator();
		d_copy_menu.add(item);
	}

	private void add_holders_item(Ggit.OId commit)
	{
		var source = d_line_history != null ? d_line_history : d_history;
		var item = new Gtk.MenuItem.with_label(_("Branches and tags with this commit"));
		var submenu = new Gtk.Menu();

		if (source == null)
		{
			return;
		}

		var holders = source.refs_holding(commit, d_refs);

		holders.sort((a, b) => strcmp(a.short_name, b.short_name));

		foreach (var kind in new RefKind[] { RefKind.LOCAL, RefKind.REMOTE, RefKind.TAG })
		{
			var first = true;

			foreach (var reference in holders)
			{
				if (reference.kind != kind)
				{
					continue;
				}

				if (first && submenu.get_children() != null)
				{
					var separator = new Gtk.SeparatorMenuItem();

					separator.show();
					submenu.add(separator);
				}

				first = false;

				var check = new Gtk.CheckMenuItem.with_label(reference.short_name);
				var name = reference.name;

				check.active = d_ticks.contains(name);
				check.toggled.connect(() => {
					var ticks = this.ticks;

					if (check.active)
					{
						ticks.add(name);
					}
					else
					{
						ticks.remove(name);
					}

					set_ticks(ticks);
				});
				check.show();
				submenu.add(check);
			}
		}

		item.submenu = submenu;
		item.sensitive = submenu.get_children() != null;
		item.show();
		d_copy_menu.add(item);
	}

	private void add_line_items(Gitg.DiffViewFile file, Gtk.TextView view, Gtk.Widget popup)
	{
		var menu = popup as Gtk.Menu;
		var commit = d_diff.commit;

		if (menu == null || commit == null)
		{
			return;
		}

		Gtk.TextIter start;
		Gtk.TextIter end;
		var selected = view.buffer.get_selection_bounds(out start, out end);
		var from = selected ? start.get_offset() : view.get_data<int>("gitrlf-click");
		var to = selected ? end.get_offset() : from;
		var rows = file.get_lines();
		var origins = new Ggit.DiffLineType[rows.size];
		var old_numbers = new int[rows.size];
		var new_numbers = new int[rows.size];
		var offsets = new int[rows.size];
		var views = file.get_text_views();
		var side = 0;

		for (var i = 0; i < rows.size; i++)
		{
			origins[i] = rows[i].get_origin();
			old_numbers[i] = rows[i].get_old_lineno();
			new_numbers[i] = rows[i].get_new_lineno();
			offsets[i] = file.get_line_offset(view, i);
		}

		for (var i = 0; i < views.length; i++)
		{
			if (views[i] == view)
			{
				side = i;
			}
		}

		var lines = LineHistory.of_view(origins, old_numbers, new_numbers, offsets, from, to, side, file.split);

		if (lines == null)
		{
			return;
		}

		var delta = file.info.delta;
		var path = lines.from_parent ? delta.get_old_file().get_path() : delta.get_new_file().get_path();
		var dig = lines.from_parent ? diff_parent(commit) : commit.get_id();

		if (dig == null || path == null)
		{
			return;
		}

		var separator = new Gtk.SeparatorMenuItem();
		var item = new Gtk.MenuItem.with_label(selected ? _("Show history of the selected lines") : _("Show history of this line"));

		item.activate.connect(() => show_line_history(lines, path, dig));
		separator.show();
		item.show();
		menu.append(separator);
		menu.append(item);

		var line = LineHistory.line_at(offsets, view.get_data<int>("gitrlf-click"));
		var parent = diff_parent(commit);
		var old_path = delta.get_old_file().get_path();

		if (line < 0 || origins[line] == Ggit.DiffLineType.ADDITION || old_numbers[line] <= 0 || parent == null || old_path == null)
		{
			return;
		}

		var blame = new Gtk.MenuItem.with_label(_("Go to the commit that last changed this line"));
		var number = old_numbers[line];

		blame.activate.connect(() => go_to_blame(parent, old_path, number));
		blame.show();
		menu.append(blame);
	}

	private void add_merge_item(Ggit.OId commit)
	{
		Ref? branch = null;

		foreach (var reference in d_refs)
		{
			if (reference.head && reference.kind == RefKind.LOCAL)
			{
				branch = reference;
			}
		}

		if (branch == null)
		{
			return;
		}

		var item = new Gtk.MenuItem.with_label(_("Merged into..."));
		var cancellable = menu_search();
		var name = branch.short_name;
		var target = branch.target.to_string();

		item.sensitive = false;
		item.show();
		d_copy_menu.add(item);

		find_merge.begin(commit.to_string(), target, cancellable, (obj, res) => {
			string? merge;

			try
			{
				merge = find_merge.end(res);
			}
			catch (Error e)
			{
				return;
			}

			if (cancellable.is_cancelled())
			{
				return;
			}

			if (merge == null)
			{
				item.hide();
			}
			else if (merge == commit.to_string())
			{
				item.label = _("Made on %s").printf(name);
			}
			else
			{
				var id = new Ggit.OId.from_string(merge);
				var reference = branch.name;

				item.label = _("Merged into %s by %s").printf(name, merge.substring(0, 7));
				item.sensitive = true;
				item.activate.connect(() => {
					if (!d_ticks.contains(reference))
					{
						var ticks = this.ticks;

						ticks.add(reference);
						set_ticks(ticks);
					}

					select(id);
				});
			}

			d_copy_menu.fit();
		});
	}

	private void add_show_item()
	{
		var item = new Gtk.MenuItem.with_label(_("Show diff"));

		item.activate.connect(() => {
			set_details(true);
		});
		item.show();
		d_copy_menu.add(item);
	}

	private void add_show_line_item(Ref reference, CopyMenu menu)
	{
		foreach (var line in d_hidden_lines)
		{
			if (reference.name in line)
			{
				var item = new Gtk.MenuItem.with_label(_("Show line"));

				item.activate.connect(() => show_line(line));
				item.show();
				menu.add_separator();
				menu.add(item);
				return;
			}
		}
	}

	private void add_split_item(Ref reference, CopyMenu menu)
	{
		var item = new Gtk.MenuItem.with_label(_("Go to where it splits from"));
		var submenu = new Gtk.Menu();

		foreach (var other in d_paned.refs_list.refs_in_order())
		{
			if (other.name == reference.name || !d_ticks.contains(other.name))
			{
				continue;
			}

			var entry = new Gtk.MenuItem.with_label(other.short_name);

			entry.activate.connect(() => go_to_split(reference, other));
			entry.show();
			submenu.add(entry);
		}

		item.submenu = submenu;
		item.sensitive = submenu.get_children() != null;
		item.show();
		menu.add_separator();
		menu.add(item);
	}

	public void apply(string text, bool ignore_case, bool regex, string[] paths)
	{
		drop_lines();

		if (string.joinv("\n", paths) != string.joinv("\n", d_paths) || (paths.length > 0 && (d_cases[SearchChoice.FILES] != d_files_case || d_regexes[SearchChoice.FILES] != d_files_regex)))
		{
			read_paths(paths, text != "" ? text : null, ignore_case, regex);
			return;
		}

		if (text != "")
		{
			apply_filter(text, ignore_case, regex);
			return;
		}

		if (d_paths.length == 0)
		{
			lift_filter();
			return;
		}

		stop_search();
		d_text = null;
		d_regex = false;
		show_base();
	}

	private void apply_choice()
	{
		if (choice_problem() != null)
		{
			return;
		}

		switch_choice(d_choice, true);
	}

	public void apply_filter(string text, bool ignore_case, bool regex = false)
	{
		if (d_repository == null || d_full == null)
		{
			return;
		}

		var waiting = d_waiting;

		drop_lines();
		d_find_closed = false;
		d_text = text;
		d_ignore_case = ignore_case;
		d_regex = regex;
		search(waiting);
		show_path_bar();

		if (waiting)
		{
			show_ticks();
		}
	}

	private void author_data_func(Gtk.CellLayout layout, Gtk.CellRenderer cell, Gtk.TreeModel model, Gtk.TreeIter iter)
	{
		var commit = d_model.commit_from_iter(iter);

		if (commit != null)
		{
			embolden(cell, commit);
		}

		if (commit != null && !d_query.is_empty)
		{
			((Gtk.CellRendererText)cell).markup = Search.marked(commit.get_author().get_name(), d_query.author_marks());
		}
	}

	private static double bend_x(double from, double to, double down)
	{
		var low = 0.0;
		var high = 1.0;

		for (var i = 0; i < 20; i++)
		{
			var middle = (low + high) / 2;

			if (middle * (1.5 - 1.5 * middle + middle * middle) < down)
			{
				low = middle;
			}
			else
			{
				high = middle;
			}
		}

		return from + (to - from) * low * low * (3 - 2 * low);
	}

	private static string bold_list(string[] paths)
	{
		var names = new string[0];

		foreach (var path in paths)
		{
			names += "<b>%s</b>".printf(Markup.escape_text(path));
		}

		return string.joinv(", ", names);
	}

	private bool changes_apply()
	{
		return d_lines == null && (d_text != null || d_paths.length > 0);
	}

	public async void check_changes()
	{
		if (d_repository == null || d_checking != null)
		{
			return;
		}

		var checking = new Cancellable();
		var current = d_repository;
		var reads = d_reads;
		var context = d_diff.options.n_context_lines;
		Ggit.Diff? staged = null;
		Ggit.Diff? unstaged = null;
		string? staged_key = null;
		string? unstaged_key = null;

		d_checking = checking;

		try
		{
			if (d_checked == null)
			{
				d_checked = Repository.open(d_repository.location);
			}

			var repository = d_checked;

			yield Gitg.Async.thread(() => {
				staged = Changes.staged(repository, context);
				unstaged = Changes.unstaged(repository, context);
				staged_key = Changes.key(repository, staged);
				unstaged_key = Changes.key(repository, unstaged);
			});
		}
		catch (Error e)
		{
			staged_key = null;
		}

		if (checking.is_cancelled())
		{
			return;
		}

		d_checking = null;

		if (staged_key == null || current != d_repository || reads != d_reads
		    || (staged_key == d_staged_key && unstaged_key == d_unstaged_key))
		{
			return;
		}

		d_checked = null;
		take_changes(staged, unstaged, staged_key, unstaged_key);
	}

	private static string choice_name(SearchChoice choice)
	{
		switch (choice)
		{
		case SearchChoice.LINES:
			return _("Changed lines");
		case SearchChoice.FILES:
			return _("Files");
		default:
			return _("Messages, authors and hashes");
		}
	}

	private string? choice_problem()
	{
		string[] paths;

		if (d_choice == SearchChoice.MESSAGES)
		{
			return typed_query().problem;
		}

		if (choice_regex_error() != null)
		{
			return _("Bad regex");
		}

		if (d_choice == SearchChoice.FILES && !typed_paths(out paths))
		{
			return _("A quote is not closed");
		}

		return null;
	}

	private string? choice_regex_error()
	{
		if (d_choice == SearchChoice.MESSAGES)
		{
			return typed_query().regex_error;
		}

		if (d_choice == SearchChoice.LINES)
		{
			return new TextMatch(d_typed[SearchChoice.LINES], d_cases[SearchChoice.LINES], d_regexes[SearchChoice.LINES]).error;
		}

		if (d_choice == SearchChoice.FILES && d_regexes[SearchChoice.FILES])
		{
			return new TextMatch(d_typed[SearchChoice.FILES].strip(), d_cases[SearchChoice.FILES], true).error;
		}

		return null;
	}

	private void choose(SearchChoice choice)
	{
		d_choice = choice;
		show_typed();
		show_choice();
		show_match_count();

		if (d_search_bar.search_mode_enabled)
		{
			d_search_entry.grab_focus();
		}
	}

	private string clauses(bool singular)
	{
		var parts = new string[0];
		var whose = new bool[0];

		if (messages_apply())
		{
			var text = bold_list({ d_query.text });

			parts += singular ? _("matches %s in the message, author or hash").printf(text) : _("match %s in the message, author or hash").printf(text);
			whose += false;
		}

		if (d_paths.length > 0)
		{
			var names = d_files_regex ? _("a path that matches %s").printf(bold_list(d_paths)) : bold_list(d_paths);

			parts += (singular ? _("changes %s") : _("change %s")).printf(names);
			whose += false;
		}

		if (d_text != null && d_regex)
		{
			parts += _("added or removed lines match %s").printf(bold_list({ d_text }));
			whose += true;
		}
		else if (d_text != null)
		{
			parts += singular ? _("adds or removes %s").printf(bold_list({ d_text })) : _("add or remove %s").printf(bold_list({ d_text }));
			whose += false;
		}

		for (var i = 0; i < parts.length; i++)
		{
			if (whose[i])
			{
				parts[i] = _("whose %s").printf(parts[i]);
			}
			else if (i == 0)
			{
				parts[i] = _("that %s").printf(parts[i]);
			}
		}

		if (parts.length == 3)
		{
			return _("%s, %s and %s").printf(parts[0], parts[1], parts[2]);
		}

		return parts.length == 2 ? _("%s and %s").printf(parts[0], parts[1]) : parts[0];
	}

	private void colour_branches()
	{
		var path = d_repository.get_location().get_path();
		var saved = new VariantDict(d_state.get_value("branch-colours"));
		var stored = saved.lookup_value(path, new VariantType("a{si}"));
		var known = new Gee.HashMap<string, int>();

		if (stored != null)
		{
			var iter = stored.iterator();
			string name;
			int index;

			while (iter.next("{si}", out name, out index))
			{
				known[name] = index;
			}
		}

		d_colours = new BranchColours(known, d_refs);
		save_colours();
	}

	private string[]? combined_paths(Gitg.Commit[] picked)
	{
		var paths = new Gee.TreeSet<string>();

		foreach (var pick in picked)
		{
			var shown = shown_paths(pick.get_id());

			if (shown == null)
			{
				return null;
			}

			paths.add_all_array(shown);
		}

		return paths.to_array();
	}

	private void compare_in_tool(Ggit.DiffDelta delta)
	{
		var commit = d_diff.commit;
		var directory = git_directory();

		if (d_diff.diff == d_combined)
		{
			DiffTool.compare_picks_file.begin(
				d_squash, directory, d_combined_picks, delta, (obj, res) =>
				finish_tool(() => DiffTool.compare_picks_file.end(res)));
		}
		else if (commit != null)
		{
			DiffTool.compare_file.begin(
				d_repository, directory, DiffTool.label(d_diff.parent_commit),
				DiffTool.label(commit), delta, false, (obj, res) =>
				finish_tool(() => DiffTool.compare_file.end(res)));
		}
		else if (d_paned.changes.get_selected_row() == d_paned.staged_row)
		{
			DiffTool.compare_file.begin(
				d_repository, directory, "HEAD", "staged", delta, false,
				(obj, res) => finish_tool(() => DiffTool.compare_file.end(res)));
		}
		else
		{
			DiffTool.compare_file.begin(
				d_repository, directory, "staged", "working-tree", delta, true,
				(obj, res) => finish_tool(() => DiffTool.compare_file.end(res)));
		}
	}

	private void date_data_func(Gtk.CellLayout layout, Gtk.CellRenderer cell, Gtk.TreeModel model, Gtk.TreeIter iter)
	{
		var commit = d_model.commit_from_iter(iter);

		if (commit != null)
		{
			embolden(cell, commit);
		}
	}

	private Ggit.OId? diff_parent(Gitg.Commit commit)
	{
		var parent = d_diff.parent_commit;

		if (parent != null)
		{
			return parent.get_id();
		}

		var parents = commit.get_parents();

		return parents.size > 0 ? parents.get_id(0) : null;
	}

	private string? diff_selection(out Gtk.TextView? view, out int offset)
	{
		var window = d_box.get_toplevel() as Gtk.Window;

		view = window != null ? window.get_focus() as Gtk.TextView : null;
		offset = 0;

		if (view == null || !view.is_ancestor(d_diff))
		{
			return null;
		}

		Gtk.TextIter start;
		Gtk.TextIter end;

		if (!view.buffer.get_selection_bounds(out start, out end) || start.get_line() != end.get_line())
		{
			return null;
		}

		offset = start.get_offset();

		return view.buffer.get_text(start, end, false);
	}

	private void drop_lines()
	{
		if (d_line_search != null)
		{
			d_line_search.cancel();
			d_line_search = null;
		}

		d_lines = null;
		d_line_history = null;
		d_line_label = null;
	}

	private void drop_squash()
	{
		if (d_squash != null)
		{
			d_squash.remove();
		}
	}

	private void embolden(Gtk.CellRenderer cell, Gitg.Commit commit)
	{
		var bold = (changes_apply() || messages_apply()) && !d_only_matches.active && matches_row(commit);

		((Gtk.CellRendererText)cell).weight = bold ? Pango.Weight.BOLD : Pango.Weight.NORMAL;
	}

	public bool escape()
	{
		if (d_find_bar.search_mode_enabled)
		{
			d_find_bar.search_mode_enabled = false;
			return true;
		}

		if (d_paned.details_only)
		{
			d_paned.details_only = false;
			return true;
		}

		if (d_paned.details_visible)
		{
			var window = d_paned.get_toplevel() as Gtk.Window;

			d_paned.details_visible = false;

			if (window == null || window.get_focus() == null)
			{
				d_paned.commit_list_view.grab_focus();
			}

			return true;
		}

		if (d_search_bar.search_mode_enabled)
		{
			d_search_bar.search_mode_enabled = false;
			return true;
		}

		return false;
	}

	private int[] every_row()
	{
		var ret = new int[d_model.size];

		for (var i = 0; i < ret.length; i++)
		{
			ret[i] = i;
		}

		return ret;
	}

	private bool fill_changes_menu(double x, double y)
	{
		var row = d_paned.changes.get_row_at_y((int)y);
		var staged = row == d_paned.staged_row;
		var item = new Gtk.MenuItem.with_label(_("Open diff in difftool"));

		item.activate.connect(() => {
			DiffTool.compare_diff.begin(d_repository, git_directory(),
			                            staged ? "HEAD" : "staged",
			                            staged ? "staged" : "working-tree",
			                            staged ? d_staged : d_unstaged,
			                            !staged, (obj, res) =>
				finish_tool(() => DiffTool.compare_diff.end(res)));
		});
		item.show();
		d_changes_menu.add(item);

		return true;
	}

	private bool fill_commit_menu(double x, double y)
	{
		var view = d_paned.commit_list_view;
		int bin_x;
		int bin_y;
		int cell_x;
		int cell_width;
		int hot_x;
		Gtk.TreePath? path;
		Gtk.TreeViewColumn? column;
		Gtk.TreeIter iter;

		view.convert_widget_to_bin_window_coords((int)x, (int)y, out bin_x, out bin_y);

		if (!view.get_path_at_pos(bin_x, bin_y, out path, out column, out cell_x, null))
		{
			return false;
		}

		d_model.get_iter(out iter, path);

		var commit = d_model.commit_from_iter(iter);

		if (commit == null)
		{
			return false;
		}

		var picked = view.get_selection().path_is_selected(path);
		var commits = picked ? picks() : new Gitg.Commit[] { commit };

		if (column == d_paned.column_subject)
		{
			var lanes = (Gitg.CellRendererLanes)view.find_cell_at_pos(column, path, cell_x, out cell_width);
			var label = lanes.get_ref_at_pos(view, cell_x, cell_width, out hot_x);

			if (label != null)
			{
				var names = commits.length == 1
				            ? new string[] { label.parsed_name.shortname }
				            : names_of_kind(commits, label.parsed_name.rtype);
				var caption = names.length == 1
				              ? _("Copy name")
				              : ngettext("Copy %d name", "Copy %d names", names.length).printf(names.length);

				d_copy_menu.add_copy(caption, string.joinv("\n", names));
			}
		}

		if (d_menu_search != null)
		{
			d_menu_search.cancel();
		}

		d_menu_search = new Cancellable();
		var copy_hashes = commits.length == 1
		                  ? _("Copy hash")
		                  : ngettext("Copy %d hash", "Copy %d hashes", commits.length).printf(commits.length);

		d_copy_menu.add_copy(copy_hashes, hashes(commits));
		add_hide_item(commit.get_id());
		add_collapse_items(commit.get_id());
		d_copy_menu.add_separator();
		add_holders_item(commit.get_id());
		add_first_tag_item(commit.get_id());
		add_merge_item(commit.get_id());
		d_copy_menu.add_separator();

		if (picked && !d_paned.details_visible)
		{
			add_show_item();
		}

		add_compare_item(commits);

		if (commits.length == 1)
		{
			add_browse_item(commit);
		}

		return true;
	}

	private void fill_find_bar(bool refill)
	{
		if (d_text == null || d_search != null || d_lines != null || !d_paned.details_visible || d_diff.commit == null)
		{
			return;
		}

		if (!d_find_bar.search_mode_enabled && d_find_closed)
		{
			return;
		}

		if (!d_find_bar.search_mode_enabled || refill)
		{
			d_find_bar.fill(d_text, !d_ignore_case, d_regex);
		}

		d_find_bar.step_to_start();
	}

	private Ggit.OId[] find_beyond()
	{
		var source = d_line_history != null ? d_line_history : d_history;
		var found = new Ggit.OId[0];

		if (source == null || d_query.is_empty || d_query.problem != null)
		{
			return found;
		}

		for (var i = 0; i < source.size; i++)
		{
			var commit = source.at(i);

			if (d_query.matches(commit))
			{
				found += commit.get_id();
			}
		}

		return found;
	}

	private void finish_tool(Finish finish)
	{
		try
		{
			finish();
		}
		catch (Error e)
		{
			show_error(_("Could not open the difftool"), e.message);
		}
	}

	private void find_matches()
	{
		show_query(typed_query());
	}

	private async string? find_merge(string commit, string branch, Cancellable cancellable) throws Error
	{
		var directory = git_directory();
		var line = yield History.git_async(directory, { "rev-list", "--first-parent", branch }, null, cancellable);

		if (commit in line)
		{
			return commit;
		}

		var on_line = new Gee.HashSet<string>();

		foreach (var id in line)
		{
			on_line.add(id);
		}

		var path = yield History.git_async(directory, { "rev-list", "--ancestry-path", commit + ".." + branch }, null, cancellable);
		string? merge = null;

		foreach (var id in path)
		{
			if (on_line.contains(id))
			{
				merge = id;
			}
		}

		return merge;
	}

	private void fit_changes_rows()
	{
		var view = d_paned.commit_list_view;
		Gdk.Rectangle area;

		view.get_background_area(new Gtk.TreePath.first(), null, out area);

		if (area.height > 0)
		{
			d_paned.unstaged_row.height_request = area.height;
			d_paned.staged_row.height_request = area.height;
		}
	}

	private void fit_lines_column()
	{
		var column = d_paned.column_lines;
		var view = d_paned.commit_list_view;
		var widest = LineCounts.text_of(LINE_WIDEST, LINE_WIDEST).split("/");
		var index = 0;
		int separator;
		int focus;
		int digit;

		view.style_get("horizontal-separator", out separator,
		               "focus-line-width", out focus);
		view.create_pango_layout("0").get_pixel_size(out digit, null);

		var total = separator + 2 * digit;

		foreach (var renderer in column.get_cells())
		{
			var cell = (Gtk.CellRendererText)renderer;
			int least;
			int width;

			cell.text = widest[index++];
			cell.get_preferred_width(view, out least, out width);
			cell.width = width;
			total += width + 2 * focus;
		}

		column.get_cells().data.width += digit;
		column.fixed_width = total;
	}

	private void fold_changed()
	{
		remember();
		show_ticks();
	}

	private uint folded(Ggit.OId tip)
	{
		return !searching() && tip in d_collapsed && d_runs.has_key(tip) ? d_runs[tip].size : 0;
	}

	private bool follows()
	{
		return d_repository != null && d_paths.length > 0 && !d_files_regex && Filter.is_one_file(d_repository, pathspec());
	}

	private File git_directory()
	{
		if (directory != null)
		{
			return directory;
		}

		var top = d_repository.get_workdir();

		if (top != null)
		{
			return top;
		}

		return d_repository.get_location();
	}

	private string[] git_paths()
	{
		return Filter.pathspecs(d_paths, d_files_case || follows());
	}

	private void go(int direction)
	{
		if (pending(d_choice))
		{
			apply_choice();
			show_match_count();
			return;
		}

		step(direction);
	}

	private void go_to(Ggit.OId id, string hidden)
	{
		if (d_model.path_from_commit(id) != null || unfold(id))
		{
			select(id);
			return;
		}

		d_hidden_target = id;
		show_hint(hidden, true);
	}

	private void go_to_blame(Ggit.OId parent, string path, int line)
	{
		var cancellable = new Cancellable();

		if (d_blame != null)
		{
			d_blame.cancel();
		}

		d_blame = cancellable;

		LineHistory.blame.begin(top_directory(), parent, path, line, cancellable, (obj, res) => {
			Ggit.OId? found;
			string? name;

			try
			{
				found = LineHistory.blame.end(res, out name);
			}
			catch (Error e)
			{
				if (!cancellable.is_cancelled())
				{
					show_error(_("Could not find the commit that last changed the line"), e.message);
				}

				return;
			}

			if (cancellable.is_cancelled() || found == null)
			{
				return;
			}

			d_blame = null;
			d_unfold_commit = found;
			d_unfold_path = name != null ? name : path;
			go_to(found, _("%s last changed this line. The search hides it.").printf(found.to_string().substring(0, 7)));
		});
	}

	private void go_to_split(Ref from, Ref other)
	{
		var cancellable = new Cancellable();
		var names = "%s and %s".printf(from.short_name, other.short_name);

		if (d_blame != null)
		{
			d_blame.cancel();
		}

		d_blame = cancellable;

		History.git_async.begin(git_directory(), { "merge-base", from.target.to_string(), other.target.to_string() }, null, cancellable, (obj, res) => {
			string[] records;

			try
			{
				records = History.git_async.end(res);
			}
			catch (Error e)
			{
				if (!cancellable.is_cancelled())
				{
					show_hint(_("%s share no commit.").printf(names), false);
				}

				return;
			}

			if (cancellable.is_cancelled())
			{
				return;
			}

			d_blame = null;

			if (records.length == 0 || records[0] == "")
			{
				show_hint(_("%s share no commit.").printf(names), false);
				return;
			}

			var found = new Ggit.OId.from_string(records[0]);

			go_to(found, _("%s is where they split. The search hides it.").printf(records[0].substring(0, 7)));
		});
	}

	private void hash_data_func(Gtk.CellLayout layout, Gtk.CellRenderer cell, Gtk.TreeModel model, Gtk.TreeIter iter)
	{
		var commit = d_model.commit_from_iter(iter);

		if (commit != null)
		{
			((Gtk.CellRendererText)cell).markup = Search.marked(commit.get_id().to_string().substring(0, 7), d_query.hash_marks());
			embolden(cell, commit);
		}
	}

	private string hashes(Gitg.Commit[] commits)
	{
		var lines = new string[0];

		foreach (var commit in commits)
		{
			lines += commit.get_id().to_string();
		}

		return string.joinv("\n", lines);
	}

	private void hide_line(Gee.Set<string> names)
	{
		var ticks = this.ticks;

		ticks.remove_all(names);
		d_hidden_lines.add(names);
		set_ticks(ticks);
	}

	public void jump(string name)
	{
		if (!d_ticks.contains(name))
		{
			var ticks = this.ticks;
			ticks.add(name);
			set_ticks(ticks);
		}

		foreach (var reference in d_refs)
		{
			if (reference.name == name && shown_history() != null)
			{
				var start = shown_history().start_of(reference.target);

				if (start != null)
				{
					select(start);
				}
			}
		}
	}

	private static int label_rank(Gitg.Ref label)
	{
		switch (label.parsed_name.rtype)
		{
		case Gitg.RefType.BRANCH:
			return 0;
		case Gitg.RefType.REMOTE:
			return 1;
		default:
			return 2;
		}
	}

	public string[] labels_for(Gitg.Commit commit)
	{
		var names = new string[0];

		foreach (var label in ticked_labels(commit))
		{
			names += label.parsed_name.shortname;
		}

		return names;
	}

	private void keep_top(Gitg.Commit[] before, double scroll, int height)
	{
		if (height == 0)
		{
			return;
		}

		d_hold = 0;
		d_hold_height = height;

		if (scroll <= 0)
		{
			return;
		}

		var top = (int)(scroll / height);

		d_hold = d_model.size * height;

		for (var i = top; i < before.length; i++)
		{
			var path = d_model.path_from_commit(before[i].get_id());

			if (path != null)
			{
				d_hold = path.get_indices()[0] * height + (i == top ? scroll - top * height : 0);
				return;
			}
		}
	}

	private Gee.Set<Ggit.OId> labelled()
	{
		var found = History.id_set();

		foreach (var reference in d_refs)
		{
			if (d_ticks.contains(reference.name))
			{
				found.add(reference.target);
			}
		}

		return found;
	}

	private void lanes_data_func(Gtk.CellLayout layout, Gtk.CellRenderer cell, Gtk.TreeModel model, Gtk.TreeIter iter)
	{
		var lanes = (Gitg.CellRendererLanes)cell;
		var commit = d_model.commit_from_iter(iter);

		if (commit == null)
		{
			return;
		}

		var next = iter;
		Gitg.Commit? next_commit = null;

		if (d_model.iter_next(ref next))
		{
			next_commit = d_model.commit_from_iter(next);
		}

		var prev = iter;
		Gitg.Commit? prev_commit = null;

		if (d_model.iter_previous(ref prev))
		{
			prev_commit = d_model.commit_from_iter(prev);
		}

		d_labels = ticked_labels(commit);

		lanes.commit = commit;
		lanes.next_commit = next_commit;
		lanes.prev_commit = prev_commit;
		lanes.labels = d_labels;
		lanes.folded = folded(commit.get_id());
		embolden(cell, commit);

		if (!d_query.is_empty)
		{
			lanes.markup = Search.marked(commit.get_subject(), d_query.subject_marks());
		}
	}

	private void lift_all()
	{
		d_typed = { "", "", "" };
		show_typed();
		lift_searches();
	}

	public void lift_filter()
	{
		stop_search();
		d_text = null;
		d_regex = false;

		if (d_paths.length > 0)
		{
			var unlimited = scans();

			d_paths = new string[0];
			d_files_regex = false;
			limit_diff();
			d_names = null;

			try
			{
				d_full = unlimited ? d_full : read_history(d_refs);
			}
			catch (Error e)
			{
				show_error(_("Could not read the history"), e.message);
			}
		}

		d_history = d_full;
		d_paned.refs_list.set_refs(d_refs, d_ticks, d_history);
		show_path_bar();
		show_ticks();
	}

	private void lift_lines()
	{
		drop_lines();
		show_path_bar();
		show_ticks();
	}

	private void lift_searches()
	{
		if (d_query.is_empty && d_text == null && d_paths.length == 0 && d_search == null)
		{
			return;
		}

		d_query = new SearchQuery("", false, false);
		lift_filter();
	}

	private void light_selection(bool lit)
	{
		var style = d_paned.commit_list_view.get_style_context();

		if (lit)
		{
			style.remove_class("unlit");
		}
		else
		{
			style.add_class("unlit");
		}
	}

	private void limit_diff()
	{
		var flags = d_diff.options.flags & ~Ggit.DiffOption.IGNORE_CASE;

		d_diff.options.flags = d_paths.length > 0 && !d_files_case && !d_files_regex ? flags | Ggit.DiffOption.IGNORE_CASE : flags;
		d_diff.options.pathspec = pathspec();
	}

	private bool line_at(int row, int x, int y, int height, out uint line,
	                     out int top)
	{
		var lanes = d_paned.renderer_subject;
		var width = (double)lanes.lane_width;
		var dot = lanes.dot_width / 2.0;
		var commit = d_model.get_row(row);
		var middle = height / 2.0;
		var upper = y < middle ? row - 1 : row;
		var down = (y < middle ? y + middle : y - middle) / height;
		var nearest = width / 2;
		var found = false;

		line = commit.lane.line;
		top = row;

		if (Math.fabs(x - lanes.lane_centre(commit, commit.mylane)) <= dot
		    && Math.fabs(y - middle) <= dot)
		{
			return true;
		}

		if (upper < 0 || upper + 1 >= d_model.size)
		{
			return false;
		}

		var upper_row = d_model.get_row(upper);
		var lower_row = d_model.get_row(upper + 1);
		unowned SList<Gitg.Lane> above = upper_row.get_lanes();
		var to = 0;

		foreach (var lane in lower_row.get_lanes())
		{
			if ((lane.tag & Gitg.LaneTag.HIDDEN) == 0)
			{
				foreach (var from in lane.from)
				{
					var gap = Math.fabs(x - bend_x(lanes.lane_centre(upper_row, from),
					                               lanes.lane_centre(lower_row, to), down));

					if (gap < nearest)
					{
						nearest = gap;
						line = History.holds(above, lane.line)
						       ? above.nth_data(from).line : lane.line;
						top = upper;
						found = true;
					}
				}
			}

			to++;
		}

		return found;
	}

	private string line_markup(string piece, int index)
	{
		return "<span foreground=\"%s\">%s</span>"
			.printf(d_line_tints[index], piece);
	}

	private string[] line_names(uint line, int top)
	{
		var history = shown_history();
		var rows = new Gee.TreeMap<int, Gee.List<string>>();
		var names = new string[0];

		foreach (var reference in d_refs)
		{
			var branch = reference.name.has_prefix("refs/heads/")
			             || (reference.kind == RefKind.REMOTE
			                 && d_colours.branch_of(reference) == null);

			if (!branch || !d_ticks.contains(reference.name))
			{
				continue;
			}

			foreach (var start in history.starts_of(reference.target))
			{
				var path = d_model.path_from_commit(start);

				if (path != null && path.get_indices()[0] <= top
				    && d_model.get_row(path.get_indices()[0]).lane.line == line)
				{
					var row = path.get_indices()[0];

					if (!rows.has_key(row))
					{
						rows[row] = new Gee.ArrayList<string>();
					}

					rows[row].add(reference.short_name);
					break;
				}
			}
		}

		foreach (var row in rows.values)
		{
			foreach (var name in row)
			{
				names += name;
			}
		}

		return names;
	}

	private string? line_piece(string? text, int index)
	{
		if (text == null)
		{
			return null;
		}

		var count = text.split("/")[index];

		return count;
	}

	private void lines_data_func(Gtk.CellLayout layout, Gtk.CellRenderer cell,
	                             Gtk.TreeModel model, Gtk.TreeIter iter)
	{
		var commit = d_model.commit_from_iter(iter);

		if (commit != null)
		{
			var index = layout.get_cells().index(cell);
			var piece = line_piece(d_line_counts.text(commit.get_id()), index);
			var label = (Gtk.CellRendererText)cell;
			var view = d_paned.commit_list_view;
			var lit = view.get_selection().iter_is_selected(iter)
			          && !view.get_style_context().has_class("unlit");

			if (piece == null || lit)
			{
				label.text = piece;
			}
			else
			{
				label.markup = line_markup(piece, index);
			}

			embolden(cell, commit);
		}
	}

	private History? listed_history()
	{
		if (d_line_history != null)
		{
			return d_line_history;
		}

		return changes_apply() && !d_only_matches.active ? unlimited_history() : d_history;
	}

	private void mark_matches()
	{
		if (d_narrowed != null || (changes_apply() && d_only_matches.active))
		{
			d_matches = every_row();
		}
		else if (changes_apply())
		{
			d_matches = matching_rows();
		}
		else
		{
			d_matches = Search.find(rows(), d_query);
		}

		d_beyond = d_matches.length == 0 && !changes_apply() ? find_beyond() : new Ggit.OId[0];
		d_beyond_button.visible = d_beyond.length > 0;
		show_match_count();
		d_paned.commit_list_view.queue_draw();
		mark_message();
	}

	private void mark_message()
	{
		var marks = messages_apply() ? d_query.subject_marks()
		                             : new TextMatch[0];

		Search.mark_label(d_diff.subject_label, marks);
		Search.mark_buffer(d_diff.message_view.buffer, marks);
	}

	private bool matches_row(Gitg.Commit commit)
	{
		return d_history != null && d_history.index_of(commit.get_id()) >= 0 && (!messages_apply() || d_query.matches(commit));
	}

	private int[] matching_rows()
	{
		var found = new int[0];
		var rows = rows();

		for (var i = 0; i < rows.length; i++)
		{
			if (matches_row(rows[i]))
			{
				found += i;
			}
		}

		return found;
	}

	private Cancellable menu_search()
	{
		if (d_menu_search == null)
		{
			d_menu_search = new Cancellable();
		}

		return d_menu_search;
	}

	private bool messages_apply()
	{
		return !d_query.is_empty && d_query.problem == null;
	}

	private string[] names_of_kind(Gitg.Commit[] commits, Gitg.RefType kind)
	{
		var lines = new string[0];

		foreach (var commit in commits)
		{
			foreach (var label in ticked_labels(commit))
			{
				if (label.parsed_name.rtype == kind)
				{
					lines += label.parsed_name.shortname;
				}
			}
		}

		return lines;
	}

	private string narrow_key()
	{
		if (!d_only_matches.active || d_query.is_empty || d_query.problem != null)
		{
			return "";
		}

		return "%s\n%d%d".printf(d_query.text, (int)d_query.match_case, (int)d_query.regex);
	}

	private void offer_file_items()
	{
		foreach (var file in d_diff.get_files())
		{
			if (file.get_data<bool>("gitrlf-history-item"))
			{
				continue;
			}

			file.set_data<bool>("gitrlf-history-item", true);
			file.populate_menu.connect((menu, path) => {
				var item = new Gtk.MenuItem.with_label(_("Show history of this file"));

				if (menu.get_children() != null)
				{
					var separator = new Gtk.SeparatorMenuItem();

					separator.show();
					menu.add(separator);
				}

				item.activate.connect(() => show_file_history(path));
				item.show();
				menu.add(item);

				var compare = new Gtk.MenuItem.with_label(
					_("Open diff in difftool"));

				compare.activate.connect(() => compare_in_tool(file.info.delta));
				compare.show();
				menu.add(compare);
			});
		}
	}

	private void offer_line_history()
	{
		foreach (var file in d_diff.get_files())
		{
			if (!file.get_data<bool>("gitrlf-line-items"))
			{
				file.set_data<bool>("gitrlf-line-items", true);
				file.page_shown.connect(() => offer_line_items(file));
			}

			offer_line_items(file);

			var delta = file.info.delta;

			if (d_line_history != null && (delta.get_new_file().get_path() == d_lines_path || delta.get_old_file().get_path() == d_lines_path))
			{
				file.expanded = true;
			}

			var shown = d_diff.commit;

			if (d_unfold_path != null && shown != null && shown.get_id().equal(d_unfold_commit) && delta.get_new_file().get_path() == d_unfold_path)
			{
				file.expanded = true;
			}
		}
	}

	private void offer_line_items(Gitg.DiffViewFile file)
	{
		foreach (var view in file.get_text_views())
		{
			if (view.get_data<bool>("gitrlf-line-items"))
			{
				continue;
			}

			view.set_data<bool>("gitrlf-line-items", true);
			view.button_press_event.connect((event) => {
				int x;
				int y;
				Gtk.TextIter iter;

				if (event.button == Gdk.BUTTON_SECONDARY)
				{
					view.window_to_buffer_coords(Gtk.TextWindowType.TEXT, (int)event.x, (int)event.y, out x, out y);
					view.get_iter_at_location(out iter, x, y);
					view.set_data<int>("gitrlf-click", iter.get_offset());
				}

				return false;
			});
			view.populate_popup.connect((popup) => add_line_items(file, view, popup));
		}
	}

	public void open(Gitg.Repository repository, Gee.Set<string>? ticks, string[] paths, File? directory, string? text = null, bool ignore_case = false, bool regex = false)
	{
		Gee.List<Ref> refs;
		Gee.Set<string> resolved;

		stop_search();
		drop_lines();
		d_all = null;
		d_checked = null;
		d_find_closed = false;
		d_names = null;
		light_selection(d_paned.details_visible);
		d_text = null;
		d_regex = false;
		d_remember = ticks == null;

		try
		{
			refs = Refs.read(repository);
			resolved = ticks != null ? ticks : remembered(repository, refs);
		}
		catch (Error e)
		{
			d_repository = null;
			d_history = null;
			d_refs = new Gee.ArrayList<Ref>();
			d_ticks = new Gee.HashSet<string>();
			d_paned.refs_list.set_refs(d_refs, d_ticks, null);
			show_ticks(true);
			show_error(_("Could not read the refs"), e.message);
			return;
		}

		d_repository = repository;
		d_paths = paths;
		d_files_case = true;
		d_files_regex = false;
		d_typed[SearchChoice.FILES] = Filter.joined(paths);
		d_cases[SearchChoice.FILES] = d_cases[SearchChoice.FILES] || paths.length > 0;
		this.directory = directory;
		drop_squash();
		d_squash = new Squash(repository);
		d_line_counts = new LineCounts(git_directory());
		d_line_counts.counted.connect(() => {
			d_paned.commit_list_view.queue_draw();
		});
		d_diff.repository = repository;
		limit_diff();
		Languages.warm(repository);
		d_refs = refs;
		d_ticks = resolved;
		d_hidden_lines = d_remember ? remembered_lines(repository) : new Gee.ArrayList<Gee.Set<string>>();
		d_collapsed = d_remember ? remembered_runs(repository) : History.id_set();
		colour_branches();

		try
		{
			d_history = read_history(d_refs);
		}
		catch (Error e)
		{
			d_history = null;
			show_error(_("Could not read the history"), e.message);
		}

		d_full = d_history;
		d_paned.refs_list.set_refs(d_refs, d_ticks, d_history, true);
		d_paned.fit_sidebar();
		d_paned.restore_column_widths(repository.get_location().get_path());

		if (text != null && d_history != null)
		{
			d_text = text;
			d_ignore_case = ignore_case;
			d_regex = regex;
			d_typed[SearchChoice.LINES] = text;
			d_cases[SearchChoice.LINES] = !ignore_case;
			d_regexes[SearchChoice.LINES] = regex;
		}

		if (text != null || paths.length > 0)
		{
			show_only_matches();
			choose(text != null ? SearchChoice.LINES : SearchChoice.FILES);
			search_visible = true;
		}

		show_typed();

		if (d_history != null && (d_text != null || scans()))
		{
			search(true);
		}

		d_staged = null;
		d_staged_key = null;
		d_unstaged = null;
		d_unstaged_key = null;
		d_paned.changes.unselect_all();
		show_changes();
		read_changes();
		show_path_bar();
		show_ticks(true);
	}

	private bool opens_files(Gtk.Widget? target)
	{
		var box = target as Gtk.EventBox;

		if (box != null && box.get_child() is Gtk.Label)
		{
			foreach (var sibling in ((Gtk.Container)box.get_parent()).get_children())
			{
				if (sibling is Gtk.Expander)
				{
					return ((Gtk.Expander)sibling).expanded;
				}
			}
		}

		for (var widget = target; widget != null && widget != d_diff; widget = widget.get_parent())
		{
			if (widget is Gtk.Expander)
			{
				return ((Gtk.Expander)widget).expanded;
			}
		}

		return false;
	}

	private string[]? pathspec()
	{
		if (d_paths.length == 0 || d_files_regex)
		{
			return null;
		}

		return Filter.relative_paths(d_repository, directory, d_paths);
	}

	private bool pending(SearchChoice choice)
	{
		string[] paths;

		if (choice == SearchChoice.LINES)
		{
			var text = d_typed[SearchChoice.LINES];

			return text != (d_text != null ? d_text : "") || (text != "" && (d_cases[SearchChoice.LINES] == d_ignore_case || d_regexes[SearchChoice.LINES] != d_regex));
		}

		if (choice == SearchChoice.FILES)
		{
			var applied = d_reading != null ? d_reading : d_paths;

			return !typed_paths(out paths) || string.joinv("\n", paths) != string.joinv("\n", applied) || (paths.length > 0 && (d_cases[SearchChoice.FILES] != d_files_case || d_regexes[SearchChoice.FILES] != d_files_regex));
		}

		var typed = d_typed[SearchChoice.MESSAGES].strip();

		return typed != d_query.text || (typed != "" && (d_cases[SearchChoice.MESSAGES] != d_query.match_case || d_regexes[SearchChoice.MESSAGES] != d_query.regex));
	}

	private bool picking()
	{
		var view = d_paned.commit_list_view;
		var masks = view.get_modifier_mask(Gdk.ModifierIntent.MODIFY_SELECTION);
		Gdk.ModifierType state;

		masks |= view.get_modifier_mask(Gdk.ModifierIntent.EXTEND_SELECTION);

		Gtk.get_current_event_state(out state);

		return (state & masks) != 0;
	}

	public Gitg.Commit[] picks()
	{
		var commits = new Gitg.Commit[0];
		var selection = d_paned.commit_list_view.get_selection();

		foreach (var path in selection.get_selected_rows(null))
		{
			commits += d_model.get_row(path.get_indices()[0]);
		}

		return commits;
	}

	private void prune_hidden_lines()
	{
		var known = new Gee.HashSet<string>();

		foreach (var reference in d_refs)
		{
			known.add(reference.name);
		}

		var iter = d_hidden_lines.iterator();

		while (iter.next())
		{
			iter.get().remove_all(d_ticks);
			iter.get().retain_all(known);

			if (iter.get().is_empty)
			{
				iter.remove();
			}
		}
	}

	private void queue_details()
	{
		var clock = d_paned.commit_list_view.get_frame_clock();

		if (clock == null)
		{
			show_details();
			return;
		}

		if (!d_details_queued)
		{
			d_details_queued = true;
			ulong handler = 0;

			handler = clock.after_paint.connect(() => {
				clock.disconnect(handler);

				Idle.add(() => {
					d_details_queued = false;
					show_details();
					return false;
				});
			});
		}

		clock.request_phase(Gdk.FrameClockPhase.AFTER_PAINT);
	}

	public void read_changes()
	{
		Ggit.Diff staged;
		Ggit.Diff unstaged;
		string staged_key;
		string unstaged_key;

		if (d_repository == null)
		{
			return;
		}

		try
		{
			var context = d_diff.options.n_context_lines;

			staged = Changes.staged(d_repository, context);
			unstaged = Changes.unstaged(d_repository, context);
			staged_key = Changes.key(d_repository, staged);
			unstaged_key = Changes.key(d_repository, unstaged);
		}
		catch (Error e)
		{
			return;
		}

		d_reads++;
		take_changes(staged, unstaged, staged_key, unstaged_key);
	}

	private History read_history(Gee.List<Ref> refs) throws Error
	{
		d_repository.clear_refs_cache();

		var topological = d_settings.get_boolean("topological-order");

		if (d_paths.length > 0 && !scans())
		{
			return new History.with_paths(d_repository, refs, git_paths(), git_directory(), topological);
		}

		return new History(d_repository, refs, topological);
	}

	private void read_paths(string[] wanted, string? text, bool ignore_case, bool regex)
	{
		string[] paths = wanted;
		var match_case = d_cases[SearchChoice.FILES];
		var by_regex = d_regexes[SearchChoice.FILES];

		if (d_repository == null || d_full == null)
		{
			return;
		}

		stop_search();

		if (paths.length == 0)
		{
			lift_filter();

			if (text != null)
			{
				apply_filter(text, ignore_case, regex);
			}

			return;
		}

		if (by_regex || Filter.is_one_file(d_repository, Filter.relative_paths(d_repository, directory, paths)))
		{
			var unlimited = d_paths.length == 0 || scans();

			d_paths = paths;
			d_files_case = match_case;
			d_files_regex = by_regex;
			limit_diff();

			try
			{
				d_full = unlimited ? d_full : read_history(d_refs);
			}
			catch (Error e)
			{
				show_error(_("Could not read the history"), e.message);
				return;
			}

			d_text = text;
			d_ignore_case = ignore_case;
			d_regex = regex;
			d_find_closed = false;
			search(false);
			show_path_bar();
			return;
		}

		var cancellable = new Cancellable();

		d_search = cancellable;
		d_reading = paths;
		show_path_bar();

		History.read_paths.begin(d_repository, d_refs, Filter.pathspecs(paths, match_case), git_directory(), d_settings.get_boolean("topological-order"), cancellable, (obj, res) => {
			History history;

			try
			{
				history = History.read_paths.end(res);
			}
			catch (Error e)
			{
				if (!cancellable.is_cancelled())
				{
					d_search = null;
					d_reading = null;
					show_error(_("Could not read the history"), e.message);
					show_path_bar();
				}

				return;
			}

			if (cancellable.is_cancelled())
			{
				return;
			}

			d_search = null;
			d_reading = null;
			d_paths = paths;
			d_files_case = match_case;
			d_files_regex = false;
			limit_diff();
			d_full = history;
			d_history = history;
			d_text = null;
			d_regex = false;
			d_paned.refs_list.set_refs(d_refs, d_ticks, d_history);

			if (text != null)
			{
				apply_filter(text, ignore_case, regex);
				return;
			}

			show_path_bar();
			show_ticks();
		});
	}

	public void refresh()
	{
		if (d_repository == null)
		{
			return;
		}

		read_changes();

		var previous = new Gee.HashSet<string>();

		foreach (var reference in d_refs)
		{
			previous.add(reference.name);
		}

		Gee.List<Ref> refs;
		History history;

		try
		{
			refs = Refs.read(d_repository);
			history = read_history(refs);
		}
		catch (Error e)
		{
			show_error(_("Could not read the repository again"), e.message);
			return;
		}

		d_refs = refs;
		d_ticks = Ticks.carry(d_ticks, previous, refs);
		colour_branches();
		d_full = history;
		d_all = null;

		if (d_text != null || scans())
		{
			search(d_waiting);
		}
		else
		{
			d_history = history;
		}

		d_paned.refs_list.set_refs(d_refs, d_ticks, d_history);

		if (d_lines != null)
		{
			search_lines();
		}

		show_ticks();
	}

	private void remember()
	{
		if (!d_remember)
		{
			return;
		}

		var known = new string[0];

		foreach (var reference in d_refs)
		{
			known += reference.name;
		}

		var saved = new VariantDict(d_state.get_value("ticks"));

		saved.insert_value(d_repository.get_location().get_path(), new Variant.tuple({ new Variant.strv(d_ticks.to_array()), new Variant.strv(known) }));
		d_state.set_value("ticks", saved.end());

		var lines = new VariantBuilder(new VariantType("aas"));
		var hidden = new VariantDict(d_state.get_value("hidden-lines"));

		foreach (var line in d_hidden_lines)
		{
			lines.add_value(new Variant.strv(line.to_array()));
		}

		hidden.insert_value(d_repository.get_location().get_path(), lines.end());
		d_state.set_value("hidden-lines", hidden.end());

		var targets = History.id_set();
		var tips = new string[0];
		var collapsed = new VariantDict(d_state.get_value("collapsed-runs"));

		foreach (var reference in d_refs)
		{
			targets.add(reference.target);
		}

		d_collapsed.retain_all(targets);

		foreach (var tip in d_collapsed)
		{
			tips += tip.to_string();
		}

		collapsed.insert_value(d_repository.get_location().get_path(), new Variant.strv(tips));
		d_state.set_value("collapsed-runs", collapsed.end());
	}

	private Gee.Set<string> remembered(Gitg.Repository repository, Gee.List<Ref> refs) throws TicksError
	{
		var saved = new VariantDict(d_state.get_value("ticks")).lookup_value(repository.get_location().get_path(), new VariantType("(asas)"));

		if (saved == null)
		{
			return Ticks.resolve(null, refs);
		}

		var ticked = new Gee.HashSet<string>();
		var known = new Gee.HashSet<string>();

		ticked.add_all_array(saved.get_child_value(0).get_strv());
		known.add_all_array(saved.get_child_value(1).get_strv());

		return Ticks.carry(ticked, known, refs);
	}

	private Gee.List<Gee.Set<string>> remembered_lines(Gitg.Repository repository)
	{
		var lines = new Gee.ArrayList<Gee.Set<string>>();
		var saved = new VariantDict(d_state.get_value("hidden-lines")).lookup_value(repository.get_location().get_path(), new VariantType("aas"));

		if (saved == null)
		{
			return lines;
		}

		foreach (var names in saved)
		{
			var line = new Gee.HashSet<string>();

			line.add_all_array(names.get_strv());
			lines.add(line);
		}

		return lines;
	}

	private Gee.Set<Ggit.OId> remembered_runs(Gitg.Repository repository)
	{
		var tips = History.id_set();
		var saved = new VariantDict(d_state.get_value("collapsed-runs")).lookup_value(repository.get_location().get_path(), VariantType.STRING_ARRAY);

		if (saved == null)
		{
			return tips;
		}

		foreach (var tip in saved.get_strv())
		{
			tips.add(new Ggit.OId.from_string(tip));
		}

		return tips;
	}

	private void reveal(Ggit.OId id)
	{
		if (d_lines != null)
		{
			lift_lines();
		}

		if (d_model.path_from_commit(id) == null && d_only_matches.active)
		{
			d_only_matches.active = false;
		}

		select(id);
	}

	public Gitg.Commit[] rows()
	{
		var ret = new Gitg.Commit[0];

		for (uint i = 0; i < d_model.size; i++)
		{
			ret += d_model.get_row(i);
		}

		return ret;
	}

	private void save_colours()
	{
		var path = d_repository.get_location().get_path();
		var saved = new VariantDict(d_state.get_value("branch-colours"));
		var colours = new VariantBuilder(new VariantType("a{si}"));

		foreach (var entry in d_colours.saved.entries)
		{
			colours.add("{si}", entry.key, entry.value);
		}

		saved.insert_value(path, colours.end());
		d_state.set_value("branch-colours", saved.end());
	}

	private bool scans()
	{
		return follows() || (d_paths.length > 0 && d_files_regex);
	}

	private void search(bool waiting)
	{
		stop_search();

		var cancellable = new Cancellable();
		var tips = History.tips_of(d_refs);
		var start = git_directory();

		d_search = cancellable;
		d_waiting = waiting;

		var filter = new Filter(d_text, d_ignore_case, d_regex, d_files_regex ? new string[0] : git_paths(), follows());

		filter.path_match = d_files_regex ? new TextMatch(d_paths[0], d_files_case, true) : null;

		TextSearch.run.begin(start, d_full, tips, filter, cancellable, (obj, res) => {
			Gee.Set<Ggit.OId> matches;
			Gee.Map<Ggit.OId, Gee.List<string>> names;

			try
			{
				matches = TextSearch.run.end(res, out names);
			}
			catch (Error e)
			{
				if (!cancellable.is_cancelled())
				{
					d_search = null;
					d_waiting = false;
					d_text = null;
					d_history = d_full;
					d_paned.refs_list.set_refs(d_refs, d_ticks, d_history);
					show_error(_("Could not search the changes"), e.message);
					show_path_bar();
					show_ticks();
				}

				return;
			}

			if (cancellable.is_cancelled())
			{
				return;
			}

			d_search = null;
			d_waiting = false;
			d_names = filter.follow || filter.path_match != null ? names : null;
			d_history = new History.filtered(d_full, matches, d_refs);
			d_paned.refs_list.set_refs(d_refs, d_ticks, d_history);
			show_path_bar();
			show_ticks();
			fill_find_bar(true);
		});
	}

	private void search_lines()
	{
		var cancellable = new Cancellable();

		if (d_line_search != null)
		{
			d_line_search.cancel();
		}

		d_line_search = cancellable;
		show_path_bar();

		LineHistory.run.begin(top_directory(), d_lines_commit, d_lines_path, d_lines.start, d_lines.end, cancellable, (obj, res) => {
			Gee.Set<Ggit.OId> found;

			try
			{
				found = LineHistory.run.end(res);
			}
			catch (Error e)
			{
				if (!cancellable.is_cancelled())
				{
					show_error(_("Could not read the history of the lines"), e.message);
					lift_lines();
				}

				return;
			}

			if (cancellable.is_cancelled())
			{
				return;
			}

			d_line_search = null;
			d_line_history = new History.filtered(unlimited_history(), found, d_refs);
			show_path_bar();
			show_ticks();
		});
	}

	private bool searching()
	{
		return messages_apply() || changes_apply() || d_lines != null;
	}

	private void select(Ggit.OId id)
	{
		var path = d_model.path_from_commit(id);

		if (path == null && unfold(id))
		{
			path = d_model.path_from_commit(id);
		}

		if (path == null)
		{
			return;
		}

		d_hold = -1;
		d_paned.commit_list_view.get_selection().unselect_all();
		d_paned.commit_list_view.get_selection().select_path(path);
		d_paned.commit_list_view.scroll_to_cell(path, null, false, 0, 0);
		light_selection(true);
	}

	private int selected_row()
	{
		var commit = selected;

		if (commit == null)
		{
			return -1;
		}

		var path = d_model.path_from_commit(commit.get_id());

		return path != null ? path.get_indices()[0] : -1;
	}

	private void set_details(bool visible)
	{
		d_paned.details_visible = visible;

		if (visible && d_diff.diff != null && d_diff.diff.get_num_deltas() == 1)
		{
			d_paned.details_only = true;
		}
	}

	public void set_ticks(Gee.Set<string> ticks)
	{
		d_ticks = new Gee.HashSet<string>();
		d_ticks.add_all(ticks);
		d_paned.refs_list.set_ticks(d_ticks);
		prune_hidden_lines();
		remember();
		show_ticks();
	}

	private void show_base()
	{
		if (scans())
		{
			search(false);
			show_path_bar();
			return;
		}

		d_history = d_full;
		d_paned.refs_list.set_refs(d_refs, d_ticks, d_history);
		show_path_bar();
		show_ticks();
	}

	private void show_change_lines()
	{
		Gtk.ListBoxRow[] rows = { d_paned.staged_row, d_paned.unstaged_row };
		string?[] texts = { d_staged_lines, d_unstaged_lines };
		Gtk.Label[] labels = { d_paned.staged_added, d_paned.staged_removed,
		                       d_paned.unstaged_added,
		                       d_paned.unstaged_removed };

		for (var i = 0; i < labels.length; i++)
		{
			var row = i / 2;
			var index = i % 2;
			var piece = line_piece(texts[row], index);

			if (piece == null || rows[row].is_selected())
			{
				labels[i].set_text(piece ?? "");
			}
			else
			{
				labels[i].set_markup(line_markup(piece, index));
			}
		}
	}

	private void show_changes()
	{
		Gtk.ListBoxRow[] rows = { d_paned.staged_row, d_paned.unstaged_row };
		Gtk.Label[] counts = { d_paned.staged_count, d_paned.unstaged_count };
		Ggit.Diff?[] diffs = { d_staged, d_unstaged };

		for (var i = 0; i < rows.length; i++)
		{
			var files = diffs[i] != null ? (uint)diffs[i].get_num_deltas() : 0;

			counts[i].label = ngettext("%u file", "%u files", files)
				.printf(files);
			rows[i].visible = files > 0;

			if (!rows[i].visible && rows[i].is_selected())
			{
				d_paned.changes.unselect_row(rows[i]);
			}
		}

		d_paned.changes.visible = d_paned.staged_row.visible
		                          || d_paned.unstaged_row.visible;
		show_change_lines();
		queue_details();
	}

	private void show_choice()
	{
		string[] placeholders = { _("Search commit messages, authors and hashes"), _("Lines that commits added or removed"), _("Files or folders, split by spaces") };
		string[] tooltips = {
			_("Searches the subject and the body of each commit message, the name and the email of the author, and the hash, in the commits of the list. It does not search the changed files: pick Changed lines or Files for that.\nNarrow with author:, message:, hash:, before: and after:, as in author:\"Jane Doe\" after:2026-01. Enter searches"),
			_("Searches the lines that each commit added or removed, in every file of every ref, as git log -S does, or git log -G with Regex. Enter searches"),
			_("Files or folders, split by spaces. Globs such as '*.yaml' work. With Regex, the field is one regex for the whole path. Enter searches")
		};
		string?[] texts = { messages_apply() ? d_query.text : null, d_text, d_paths.length > 0 ? Filter.joined(d_paths) : null };

		var was = d_choosing;

		d_choosing = true;

		for (var i = 0; i < d_choice_buttons.length; i++)
		{
			var name = choice_name((SearchChoice)i);
			var typed = d_typed[i].strip();
			var dash = typed != "" && d_typed[i] != d_unticked[i] && pending((SearchChoice)i);

			d_choice_buttons[i].tooltip_text = typed != "" ? "%s: %s".printf(name, typed) : name;
			d_choice_boxes[i].active = texts[i] != null && !dash;
			d_choice_boxes[i].inconsistent = dash;
			d_choice_boxes[i].tooltip_text = dash ? _("Not searched yet. Press Enter or click the box to search it") : _("Turn this search on or off. Its text is kept");
			d_choice_boxes[i].sensitive = texts[i] != null || typed != "";
		}

		d_choosing = was;
		d_search_entry.placeholder_text = placeholders[d_choice];
		d_search_entry.tooltip_text = tooltips[d_choice];
	}

	private void show_combined(Gitg.Commit[] picked)
	{
		if (!d_paned.details_visible)
		{
			return;
		}

		var ids = new string[0];

		foreach (var pick in picked)
		{
			ids += pick.get_id().to_string();
		}

		var key = string.joinv(",", ids);

		if (d_diff.diff != d_combined || key != d_combined_key)
		{
			Gitg.Repository store;

			if (d_paths.length > 0)
			{
				d_diff.options.pathspec = combined_paths(picked);
			}

			try
			{
				d_combined = d_squash.diff(picked, d_diff.options);
				store = d_squash.open();
			}
			catch (Error e)
			{
				d_diff.commit = null;
				d_diff.diff = null;
				show_error(_("Could not combine the picked commits"),
				           e.message);
				return;
			}

			d_combined_key = key;
			d_combined_picks = picked;
			show_diff(d_combined, store, false);
		}

		show_picks(picked);
	}

	private void show_commit(Gitg.Commit commit)
	{
		d_diff.new_is_workdir = false;
		d_diff.repository = d_repository;
		d_diff.commit = commit;
	}

	private void show_details()
	{
		var row = d_paned.changes.get_selected_row();

		if (row != null)
		{
			var diff = row == d_paned.staged_row ? d_staged : d_unstaged;

			if (d_paned.details_visible && d_diff.diff != diff)
			{
				show_diff(diff, d_repository, row == d_paned.unstaged_row);
			}

			return;
		}

		var picked = picks();

		if (picked.length > 1)
		{
			show_combined(picked);
			return;
		}

		var commit = selected;

		if (commit == null && d_kept != null)
		{
			return;
		}

		if (commit == null || d_history == null)
		{
			d_diff.commit = null;

			if (d_diff.diff == d_combined)
			{
				d_diff.diff = null;
			}

			return;
		}

		if (!d_paned.details_visible || d_diff.commit == commit)
		{
			return;
		}

		if (d_paths.length > 0)
		{
			d_diff.options.pathspec = shown_paths(commit.get_id());
		}

		show_commit(commit);
		fill_find_bar(false);
	}

	private void show_diff(Ggit.Diff? diff, Gitg.Repository source,
	                       bool workdir)
	{
		d_diff.new_is_workdir = workdir;
		d_diff.repository = source;
		d_diff.diff = diff;
	}

	private void show_file_history(string path)
	{
		var top = d_repository.get_workdir();
		var wanted = path;

		if (top != null && directory != null && !directory.equal(top))
		{
			var file = top.resolve_relative_path(path);
			var relative = directory.get_relative_path(file);

			wanted = relative != null ? relative : file.get_path();
		}

		d_typed[SearchChoice.LINES] = "";
		d_typed[SearchChoice.FILES] = Filter.joined({ wanted });
		show_only_matches();
		choose(SearchChoice.FILES);
		search_visible = true;
		apply("", d_ignore_case, d_regex, { wanted });
	}

	private void show_hidden_lines()
	{
		var ticks = this.ticks;

		foreach (var line in d_hidden_lines)
		{
			ticks.add_all(line);
		}

		d_hidden_lines.clear();
		set_ticks(ticks);
	}

	private void show_hidden_note()
	{
		prune_hidden_lines();

		var count = d_hidden_lines.size;
		var note = d_paned.hidden_note;

		note.label = ngettext("%d line hidden.", "%d lines hidden.", count).printf(count) + " <a href=\"show\">%s</a>".printf(_("Show"));
		note.visible = count > 0;
	}

	private void show_hint(string text, bool lift)
	{
		d_hidden_label.label = text;
		d_lift_button.visible = lift;
		d_hidden_bar.show();
	}

	private void show_line(Gee.Set<string> line)
	{
		var ticks = this.ticks;

		ticks.add_all(line);
		d_hidden_lines.remove(line);
		set_ticks(ticks);
	}

	private void show_line_history(LineHistory lines, string path, Ggit.OId commit)
	{
		var name = "<b>%s</b>".printf(Markup.escape_text(path));
		var from = "<b>%s</b>".printf(commit.to_string().substring(0, 7));

		drop_lines();
		d_lines = lines;
		d_lines_commit = commit;
		d_lines_path = path;
		d_line_label = lines.start == lines.end ? _("History of line %s of %s, from %s").printf("<b>%d</b>".printf(lines.start), name, from)
		                                        : _("History of lines %s to %s of %s, from %s").printf("<b>%d</b>".printf(lines.start), "<b>%d</b>".printf(lines.end), name, from);
		search_lines();
	}

	private bool show_line_names(int x, int y, bool keyboard,
	                             Gtk.Tooltip tooltip)
	{
		var view = d_paned.commit_list_view;
		int bin_x;
		int bin_y;
		int cell_x;
		int cell_y;
		uint line;
		int top;
		Gtk.TreePath? path;
		Gtk.TreeViewColumn? column;
		Gdk.Rectangle area;

		view.convert_widget_to_bin_window_coords(x, y, out bin_x, out bin_y);

		if (!view.get_path_at_pos(bin_x, bin_y, out path, out column,
		                          out cell_x, out cell_y)
		    || column != d_paned.column_subject)
		{
			return false;
		}

		view.get_background_area(path, column, out area);

		if (!line_at(path.get_indices()[0], cell_x, cell_y, area.height,
		             out line, out top))
		{
			return false;
		}

		var names = line_names(line, top);

		if (names.length == 0)
		{
			return false;
		}

		tooltip.set_text(string.joinv("\n", names));

		return true;
	}

	private void show_match_count()
	{
		var problem = choice_problem();
		var waiting = problem == null && pending(d_choice);
		var empty = d_query.is_empty && !changes_apply();
		var style = d_search_entry.get_style_context();

		if (problem != null)
		{
			d_match_count.label = problem;
		}
		else if (waiting)
		{
			d_match_count.label = _("Enter to search");
		}
		else if (d_matches.length == 0 && d_beyond.length > 0)
		{
			d_match_count.label = _("No match in the ticked refs. %d in others").printf(d_beyond.length);
		}
		else
		{
			d_match_count.label = Search.count_text(d_matches, selected_row(), empty, d_query.problem);
		}

		d_match_count.tooltip_text = problem != null ? choice_regex_error() : null;

		if (problem != null || (!waiting && !empty && d_matches.length == 0 && d_search == null))
		{
			style.add_class("error");
		}
		else
		{
			style.remove_class("error");
		}
	}

	private void show_notice(string markup)
	{
		d_paned.notice.set_markup(markup);
		d_paned.stack_list.visible_child_name = "notice";
		show_details();
	}

	private void show_only_matches()
	{
		SignalHandler.block(d_only_matches, d_only_toggled);
		d_only_matches.active = true;
		SignalHandler.unblock(d_only_matches, d_only_toggled);
	}

	private void show_path_bar()
	{
		show_choice();

		if (d_lines != null)
		{
			var reading = d_line_search != null;

			d_paned.path_spinner.visible = reading;
			d_paned.path_spinner.active = reading;
			d_paned.path_bar.show_close_button = true;
			d_paned.path_label.set_markup(reading ? Markup.escape_text(_("Reading the history of lines...")) : d_line_label);
			d_paned.path_bar.show();
			return;
		}

		var searching = d_search != null;
		var changes = d_text != null || d_paths.length > 0;

		d_paned.path_spinner.visible = searching;
		d_paned.path_spinner.active = searching;
		d_paned.path_bar.show_close_button = changes || messages_apply();

		if (!changes && d_reading == null && (!messages_apply() || d_search_bar.search_mode_enabled))
		{
			d_paned.path_bar.hide();
			return;
		}

		var paths = bold_list(d_paths);
		var text = d_text != null ? bold_list({ d_text }) : "";
		string markup;

		if (d_reading != null)
		{
			markup = _("Reading the history of %s...").printf(bold_list(d_reading));
		}
		else if (searching && d_text == null)
		{
			markup = _("Reading the history of %s...").printf(paths);
		}
		else if (searching)
		{
			markup = _("Searching the changes for %s...").printf(text);
		}
		else
		{
			markup = d_only_matches.active ? _("Only commits %s").printf(clauses(false)) : _("Marked: commits %s").printf(clauses(false));
		}

		if (!searching && follows())
		{
			markup += _(", following renames");
		}

		if (!searching && ((d_text != null && d_ignore_case) || (d_paths.length > 0 && !d_files_case && !follows())))
		{
			markup += _(", ignoring case");
		}

		d_paned.path_label.set_markup(markup);
		d_paned.path_bar.show();
	}

	private void show_picks(Gitg.Commit[] picked)
	{
		var buffer = d_diff.message_view.buffer;
		var hash = buffer.tag_table.lookup("gitrlf-hash")
		           ?? buffer.create_tag("gitrlf-hash", "family", "monospace");
		Gtk.TextIter end;

		buffer.text = ngettext("%d commit", "%d commits", picked.length)
			.printf(picked.length);
		buffer.get_end_iter(out end);

		foreach (var pick in picked)
		{
			buffer.insert(ref end, "\n  ", -1);
			buffer.insert_with_tags(ref end, DiffTool.label(pick), -1, hash);
			buffer.insert(ref end, "  " + pick.get_subject(), -1);
		}

		d_diff.message_view.show();
	}

	private void show_query(SearchQuery query)
	{
		var was = searching();

		d_query = query;

		if (narrow_key() != d_narrow_key || (searching() != was && !d_collapsed.is_empty))
		{
			show_ticks();
		}
		else
		{
			mark_matches();
		}

		show_path_bar();
	}

	private void show_ticks(bool from_top = false)
	{
		var picked = picks();
		var kept = picked.length > 0 ? picked[0].get_id() : d_kept;
		var before = this.rows();
		var history = shown_history();
		var pending = d_hold >= 0;
		Gdk.Rectangle area;

		d_paned.commit_list_view.get_background_area(new Gtk.TreePath.first(), null, out area);

		var height = pending ? d_hold_height : area.height;
		var scroll = from_top ? 0 : (pending ? d_hold : d_paned.commit_list_view.vadjustment.value);

		d_hold = -1;

		var rows = new Gitg.Commit[0];

		if (history != null && !d_waiting)
		{
			var tips = new Ggit.OId[0];

			foreach (var reference in d_refs)
			{
				if (d_ticks.contains(reference.name))
				{
					tips += reference.target;
				}
			}

			var mainline = History.mainline(d_repository, d_settings.get_boolean("mainline-head"));
			var colours = d_colours.of_tips(d_refs, d_ticks);
			var head = d_colours.head_of(d_ticks);

			rows = history.tick(tips, mainline, colours, head);
			d_runs = history.runs(rows, labelled());

			var left = History.id_set();

			foreach (var commit in rows)
			{
				left.add(commit.get_id());
			}

			foreach (var tip in d_collapsed)
			{
				if (folded(tip) > 0)
				{
					left.remove_all(d_runs[tip]);
				}
			}

			if (left.size < rows.length)
			{
				rows = new History.filtered(history, left, d_refs).tick(tips, mainline, colours, head);
			}

			if (d_colours.keep())
			{
				save_colours();
			}
		}

		d_paned.commit_list_view.model = null;
		d_model.set_rows(rows);
		d_paned.commit_list_view.model = d_model;
		mark_matches();

		var counted = changes_apply() && !d_only_matches.active ? unlimited_history() : d_history;
		var total = counted != null ? counted.size : 0;
		d_paned.summary.label = d_waiting ? "" : _("Showing %u of %d commits").printf(d_model.size, total);
		show_hidden_note();

		if (d_waiting)
		{
			show_notice(d_text != null ? _("Searching the changes for %s...").printf("<b>%s</b>".printf(Markup.escape_text(d_text)))
			                           : _("Reading the history of %s...").printf(bold_list(d_paths)));
			return;
		}

		if (d_ticks.size == 0)
		{
			show_notice(Markup.escape_text(_("Nothing is ticked. Tick a branch, a remote branch or a tag on the left.")));
			return;
		}

		if (d_model.size == 0 && d_line_history != null && d_narrowed == null)
		{
			show_notice(Markup.escape_text(_("No ticked ref reaches a commit that changed these lines.")));
			return;
		}

		if (d_model.size == 0 && d_narrowed != null && !changes_apply())
		{
			d_kept = kept;
			show_notice(_("No commit in the ticked refs matches %s.").printf(bold_list({ d_query.text })));
			return;
		}

		if (d_model.size == 0 && changes_apply())
		{
			d_kept = d_narrowed != null ? kept : null;
			show_notice(_("No ticked ref reaches a commit %s.").printf(clauses(true)));
			return;
		}

		d_paned.stack_list.visible_child_name = "list";

		var path = kept != null ? d_model.path_from_commit(kept) : null;

		d_kept = path == null && d_narrowed != null ? kept : null;

		if (d_model.size > 0 && d_kept == null
		    && d_paned.changes.get_selected_row() == null)
		{
			var selection = d_paned.commit_list_view.get_selection();

			selection.select_path(path ?? new Gtk.TreePath.first());

			foreach (var pick in picked)
			{
				var also = d_model.path_from_commit(pick.get_id());

				if (also != null)
				{
					selection.select_path(also);
				}
			}
		}

		keep_top(before, scroll, height);
		show_details();
	}

	private void show_typed()
	{
		d_choosing = true;
		d_search_entry.text = d_typed[d_choice];
		d_search_switches.match_case = d_cases[d_choice];
		d_search_switches.regex = d_regexes[d_choice];
		d_choice_buttons[d_choice].active = true;
		d_choosing = false;
	}

	private History? shown_history()
	{
		var key = narrow_key();
		var source = listed_history();

		if (key == "" || source == null)
		{
			d_narrow_key = key;
			d_narrowed = null;
			return source;
		}

		if (d_narrowed == null || key != d_narrow_key || d_narrow_source != source)
		{
			var found = History.id_set();

			for (var i = 0; i < source.size; i++)
			{
				var commit = source.at(i);

				if (d_query.matches(commit))
				{
					found.add(commit.get_id());
				}
			}

			d_narrowed = new History.filtered(source, found, d_refs);
			d_narrow_key = key;
			d_narrow_source = source;
		}

		return d_narrowed;
	}

	private string[]? shown_paths(Ggit.OId id)
	{
		if (d_history.index_of(id) < 0)
		{
			return null;
		}

		return d_names != null && d_names.has_key(id) ? d_names[id].to_array()
		                                              : pathspec();
	}

	public void step(int direction)
	{
		var from = selected_row();

		if (from < 0 && d_kept != null && d_history != null)
		{
			var place = d_history.index_of(d_kept);
			var above = 0;

			foreach (var row in rows())
			{
				if (d_history.index_of(row.get_id()) < place)
				{
					above++;
				}
			}

			from = direction > 0 ? above - 1 : above;
		}

		var target = Search.step(d_matches, from, direction);

		if (target >= 0)
		{
			select(d_model.get_row(target).get_id());
		}
	}

	private void stop_checking()
	{
		if (d_checking != null)
		{
			d_checking.cancel();
		}
	}

	private void stop_line_counts()
	{
		if (d_line_counts != null)
		{
			d_line_counts.stop();
		}
	}

	private void stop_search()
	{
		if (d_search != null)
		{
			d_search.cancel();
			d_search = null;
		}

		d_reading = null;
		d_waiting = false;
	}

	private void switch_choice(SearchChoice choice, bool on)
	{
		string[] paths = new string[0];

		if (choice == SearchChoice.MESSAGES && on)
		{
			find_matches();
			return;
		}

		if (choice == SearchChoice.MESSAGES)
		{
			show_query(new SearchQuery("", false, false));
			return;
		}

		if (choice == SearchChoice.LINES)
		{
			apply(on ? d_typed[SearchChoice.LINES] : "", !d_cases[SearchChoice.LINES], d_regexes[SearchChoice.LINES], d_paths);
			return;
		}

		if (on)
		{
			typed_paths(out paths);
		}

		apply(d_text != null ? d_text : "", d_ignore_case, d_regex, paths);
	}

	private void take_changes(Ggit.Diff staged, Ggit.Diff unstaged,
	                          string staged_key, string unstaged_key)
	{
		if (staged_key == d_staged_key && unstaged_key == d_unstaged_key)
		{
			return;
		}

		d_staged = staged;
		d_staged_key = staged_key;
		d_unstaged = unstaged;
		d_unstaged_key = unstaged_key;

		try
		{
			d_staged_lines = Changes.lines(staged);
			d_unstaged_lines = Changes.lines(unstaged);
		}
		catch (Error e)
		{
			d_staged_lines = null;
			d_unstaged_lines = null;
		}

		show_changes();
	}

	private void tick_and_show()
	{
		var source = d_line_history != null ? d_line_history : d_history;

		if (d_beyond.length == 0 || source == null)
		{
			return;
		}

		var newest = d_beyond[0];
		var holders = source.refs_holding(newest, d_refs);
		Ref? chosen = null;

		holders.sort((a, b) => strcmp(a.short_name, b.short_name));

		foreach (var reference in holders)
		{
			if (chosen == null && reference.head && reference.kind == RefKind.LOCAL)
			{
				chosen = reference;
			}
		}

		foreach (var kind in new RefKind[] { RefKind.LOCAL, RefKind.REMOTE, RefKind.TAG })
		{
			foreach (var reference in holders)
			{
				if (chosen == null && reference.kind == kind)
				{
					chosen = reference;
				}
			}
		}

		if (chosen == null)
		{
			return;
		}

		var ticks = this.ticks;

		ticks.add(chosen.name);
		set_ticks(ticks);
		select(newest);
	}

	private SList<Gitg.Ref> ticked_labels(Gitg.Commit commit)
	{
		var labels = new SList<Gitg.Ref>();

		foreach (var reference in d_refs)
		{
			if (reference.name == "HEAD" && d_ticks.contains("HEAD") && reference.target.equal(commit.get_id()))
			{
				try
				{
					labels.append(d_repository.lookup_reference("HEAD"));
				}
				catch {}
			}
		}

		var refs = new SList<Gitg.Ref>();

		foreach (var label in d_repository.refs_for_id(commit.get_id()))
		{
			if (d_ticks.contains(label.get_name()))
			{
				refs.append(label);
			}
		}

		refs.sort((a, b) => label_rank(a) - label_rank(b));

		foreach (var label in refs)
		{
			labels.append(label);
		}

		return labels;
	}

	public void toggle_filter()
	{
		Gtk.TextView? view;
		int offset;
		var text = diff_selection(out view, out offset);

		if (text == null && d_search_bar.search_mode_enabled && d_choice == SearchChoice.LINES)
		{
			search_visible = false;
			return;
		}

		choose(SearchChoice.LINES);

		if (text != null)
		{
			d_search_entry.text = text;
		}

		search_visible = true;
		d_search_entry.grab_focus();
	}

	public void toggle_search()
	{
		Gtk.TextView? view;
		int offset;
		var text = diff_selection(out view, out offset);

		if (text != null)
		{
			d_find_bar.take_selection(text, view, offset);
			return;
		}

		if (d_paned.details_visible && !d_find_bar.search_mode_enabled
		    && d_text == null && messages_apply() && d_find_query != d_query)
		{
			d_find_query = d_query;
			d_find_bar.search_mode_enabled = true;
			d_find_bar.fill(d_query.plain, d_query.match_case,
			                d_query.regex);
			d_find_bar.field.select_region(0, -1);
			d_find_bar.step_to_start();
			return;
		}

		if (d_paned.details_visible)
		{
			d_find_bar.search_mode_enabled = !d_find_bar.search_mode_enabled;
			return;
		}

		search_visible = !search_visible;
	}

	private File top_directory()
	{
		var top = d_repository.get_workdir();

		return top != null ? top : d_repository.get_location();
	}

	private bool typed_paths(out string[] paths)
	{
		var text = d_typed[SearchChoice.FILES].strip();

		if (d_regexes[SearchChoice.FILES])
		{
			paths = text != "" ? new string[] { text } : new string[0];
			return true;
		}

		return Filter.split(text, out paths);
	}

	private SearchQuery typed_query()
	{
		return new SearchQuery(d_typed[SearchChoice.MESSAGES].strip(), d_cases[SearchChoice.MESSAGES], d_regexes[SearchChoice.MESSAGES]);
	}

	private bool unfold(Ggit.OId id)
	{
		foreach (var tip in d_collapsed)
		{
			if (d_runs.has_key(tip) && id in d_runs[tip])
			{
				d_collapsed.remove(tip);
				fold_changed();
				return true;
			}
		}

		return false;
	}

	private History? unlimited_history()
	{
		if (d_paths.length == 0 || scans())
		{
			return d_full;
		}

		if (d_all == null)
		{
			try
			{
				d_all = new History(d_repository, d_refs, d_settings.get_boolean("topological-order"));
			}
			catch (Error e)
			{
				show_error(_("Could not read the history"), e.message);
				return d_full;
			}
		}

		return d_all;
	}
}

}
