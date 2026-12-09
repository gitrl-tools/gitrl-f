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

private class Opened : Object
{
	public Gitrlf.History history;
	public Gee.List<Gitrlf.Ref> refs;
	public Gitg.Repository repository;
}

private static string blue_rows(Gitg.Commit[] rows)
{
	var parts = new string[0];

	foreach (var commit in rows)
	{
		if (commit.lane.color.is_head)
		{
			parts += commit.get_subject();
		}
	}

	return string.joinv(",", parts);
}

private static string colour_at(Gitg.Commit[] rows, string subject, uint position)
{
	foreach (var commit in rows)
	{
		if (commit.get_subject() == subject)
		{
			var colour = commit.get_lanes().nth_data(position).color;

			return colour.is_head ? "head" : colour.idx.to_string();
		}
	}

	assert_not_reached();
}

private static uint colour_of(Gitg.Commit[] rows, string subject)
{
	foreach (var commit in rows)
	{
		if (commit.get_subject() == subject)
		{
			return commit.lane.color.idx;
		}
	}

	assert_not_reached();
}

private static Gitg.Commit[] coloured(Opened opened, string[] shorts, string[] saved = {})
{
	var known = new Gee.HashMap<string, int>();

	foreach (var pair in saved)
	{
		var parts = pair.split(":");

		known[parts[0]] = int.parse(parts[1]);
	}

	return ticked(opened, shorts, new Gitrlf.BranchColours(known, opened.refs));
}

private static string first_of(Gitg.Commit[] rows, string a, string b)
{
	foreach (var commit in rows)
	{
		if (commit.get_subject() == a || commit.get_subject() == b)
		{
			return commit.get_subject();
		}
	}

	assert_not_reached();
}

private static Gitg.Commit[] gitg_rows(Gitg.Repository repository, Ggit.OId[] include, Ggit.OId[] permanent, Ggit.SortMode mode)
{
	var model = new Gitg.CommitModel(repository);
	var loop = new MainLoop();

	model.sort_mode = mode;
	model.set_include(include);
	model.set_permanent_lanes(permanent);
	model.finished.connect(() => loop.quit());
	model.reload();
	loop.run();

	var rows = new Gitg.Commit[0];

	for (uint i = 0; i < model.size(); i++)
	{
		rows += model[i];
	}

	return rows;
}

private static string ids(Ggit.OId[] oids)
{
	var parts = new string[0];

	foreach (var oid in oids)
	{
		parts += oid.to_string();
	}

	return string.joinv(",", parts);
}

private static uint lane_of(Gitg.Commit[] rows, string subject)
{
	foreach (var commit in rows)
	{
		if (commit.get_subject() == subject)
		{
			return commit.mylane;
		}
	}

	assert_not_reached();
}

private static string lanes_of(Gitg.Commit[] rows)
{
	var text = new StringBuilder();

	foreach (var commit in rows)
	{
		text.append_printf("%s %u:", commit.get_id().to_string(), commit.mylane);

		foreach (var lane in commit.get_lanes())
		{
			if (lane.color.is_head)
			{
				text.append_printf(" head,%d", (int)lane.tag);
			}
			else
			{
				text.append_printf(" %u,%d", lane.color.idx, (int)lane.tag);
			}

			foreach (var from in lane.from)
			{
				text.append_printf(",%d", from);
			}
		}

		text.append("\n");
	}

	return text.str;
}

public static int main(string[] args)
{
	Test.init(ref args);

	Test.add_func("/gitrlf/history/a-branch-and-its-remote-keep-one-colour-side-by-side", test_a_branch_and_its_remote_keep_one_colour_side_by_side);
	Test.add_func("/gitrlf/history/a-branch-line-keeps-its-colour-over-a-line-with-no-branch", test_a_branch_line_keeps_its_colour_over_a_line_with_no_branch);
	Test.add_func("/gitrlf/history/a-checkout-puts-its-line-far-left-and-only-that-line-turns-blue", test_a_checkout_puts_its_line_far_left_and_only_that_line_turns_blue);
	Test.add_func("/gitrlf/history/a-detached-or-hidden-checkout-paints-no-line-blue", test_a_detached_or_hidden_checkout_paints_no_line_blue);
	Test.add_func("/gitrlf/history/a-folded-checked-out-line-is-blue-on-both-sides-of-the-fold", test_a_folded_checked_out_line_is_blue_on_both_sides_of_the_fold);
	Test.add_func("/gitrlf/history/a-hidden-line-split-off-another-takes-only-its-own-commits", test_a_hidden_line_split_off_another_takes_only_its_own_commits);
	Test.add_func("/gitrlf/history/a-hidden-line-takes-the-lines-that-split-off-it", test_a_hidden_line_takes_the_lines_that_split_off_it);
	Test.add_func("/gitrlf/history/a-label-ends-a-run-and-starts-the-next", test_a_label_ends_a_run_and_starts_the_next);
	Test.add_func("/gitrlf/history/a-merge-ends-a-run", test_a_merge_ends_a_run);
	Test.add_func("/gitrlf/history/a-run-ends-where-a-line-splits-off", test_a_run_ends_where_a_line_splits_off);
	Test.add_func("/gitrlf/history/a-line-colour-that-changes-is-kept-for-its-branch", test_a_line_colour_that_changes_is_kept_for_its_branch);
	Test.add_func("/gitrlf/history/a-line-with-no-branch-does-not-share-a-colour-with-a-line-it-joins", test_a_line_with_no_branch_does_not_share_a_colour_with_a_line_it_joins);
	Test.add_func("/gitrlf/history/a-line-with-no-branch-does-not-share-a-colour-with-the-line-beside-it", test_a_line_with_no_branch_does_not_share_a_colour_with_the_line_beside_it);
	Test.add_func("/gitrlf/history/a-remote-copy-ahead-keeps-its-colour-above-the-blue-line", test_a_remote_copy_ahead_keeps_its_colour_above_the_blue_line);
	Test.add_func("/gitrlf/history/a-remote-copy-with-its-own-line-keeps-its-colour", test_a_remote_copy_with_its_own_line_keeps_its_colour);
	Test.add_func("/gitrlf/history/commits-a-ticked-branch-shares-with-an-unticked-one-are-drawn", test_commits_a_ticked_branch_shares_with_an_unticked_one_are_drawn);
	Test.add_func("/gitrlf/history/count-is-rows-of-commits", test_count_is_rows_of_commits);
	Test.add_func("/gitrlf/history/graph-lines-join-from-row-to-row", test_graph_lines_join_from_row_to_row);
	Test.add_func("/gitrlf/history/lanes-are-gitgs", test_lanes_are_gitgs);
	Test.add_func("/gitrlf/history/long-history-folds-a-lane", test_long_history_folds_a_lane);
	Test.add_func("/gitrlf/history/mainline-is-the-checked-out-branch-only", test_mainline_is_the_checked_out_branch_only);
	Test.add_func("/gitrlf/history/merge-sends-a-line-to-each-parent", test_merge_sends_a_line_to_each_parent);
	Test.add_func("/gitrlf/history/only-commits-that-a-ticked-ref-reaches-are-drawn", test_only_commits_that_a_ticked_ref_reaches_are_drawn);
	Test.add_func("/gitrlf/history/order-is-git-logs", test_order_is_git_logs);
	Test.add_func("/gitrlf/history/refs-that-hold-a-commit-are-those-of-git", test_refs_that_hold_a_commit_are_those_of_git);
	Test.add_func("/gitrlf/history/shallow-boundary-ends-the-history", test_shallow_boundary_ends_the_history);
	Test.add_func("/gitrlf/history/ticking-does-not-read-the-repository-again", test_ticking_does_not_read_the_repository_again);
	Test.add_func("/gitrlf/history/the-checked-out-line-has-nothing-to-hide", test_the_checked_out_line_has_nothing_to_hide);
	Test.add_func("/gitrlf/history/the-checked-out-line-is-blue-from-its-commit-down", test_the_checked_out_line_is_blue_from_its_commit_down);
	Test.add_func("/gitrlf/history/the-stretch-above-the-checked-out-commit-keeps-the-colour-that-leads-in", test_the_stretch_above_the_checked_out_commit_keeps_the_colour_that_leads_in);
	Test.add_func("/gitrlf/history/topological-order-keeps-children-above-parents", test_topological_order_keeps_children_above_parents);
	Test.add_func("/gitrlf/history/two-branch-lines-side-by-side-do-not-share-a-colour", test_two_branch_lines_side_by_side_do_not_share_a_colour);
	Test.add_func("/gitrlf/history/two-branch-lines-two-places-apart-do-not-share-a-colour", test_two_branch_lines_two_places_apart_do_not_share_a_colour);

	return Test.run();
}

private static string line_subjects(Opened opened, string name)
{
	Ggit.OId? tip = null;
	Ggit.OId? head = null;

	foreach (var reference in opened.refs)
	{
		if (reference.short_name == name)
		{
			tip = reference.target;
		}

		if (reference.head)
		{
			head = reference.target;
		}
	}

	var rows = coloured(opened, {"master", "pipeline", "readme", "solver", "tools"});
	var line = opened.history.line_of(rows, tip, head);
	var parts = new string[0];

	foreach (var commit in rows)
	{
		if (commit.get_id() in line)
		{
			parts += commit.get_subject();
		}
	}

	return string.joinv(",", parts);
}

private static Opened open(File path, bool topological = false) throws Error
{
	var opened = new Opened();

	opened.repository = Gitrlf.Repository.open(Gitrlf.Application.discover_repository(path));
	opened.refs = Gitrlf.Refs.read(opened.repository);
	opened.history = new Gitrlf.History(opened.repository, opened.refs, topological);

	return opened;
}

private static string runs(Opened opened, string[] shorts)
{
	var rows = coloured(opened, shorts);
	var labelled = Gitrlf.History.id_set();

	labelled.add_all_array(tips(opened, shorts));

	var found = opened.history.runs(rows, labelled);
	var parts = new string[0];

	foreach (var commit in rows)
	{
		if (!found.has_key(commit.get_id()))
		{
			continue;
		}

		var names = new string[0];

		foreach (var id in found[commit.get_id()])
		{
			names += opened.history.lookup(id).get_subject();
		}

		parts += commit.get_subject() + ":" + string.joinv(",", names);
	}

	return string.joinv(";", parts);
}

private static string subjects(Gitg.Commit[] rows)
{
	var parts = new string[0];

	foreach (var commit in rows)
	{
		parts += commit.get_subject();
	}

	return string.joinv(",", parts);
}

private static void test_a_branch_and_its_remote_keep_one_colour_side_by_side()
{
	try
	{
		var repo = Repo.create();
		repo.commit("base");
		repo.git({"checkout", "--quiet", "-b", "away"});
		repo.commit("remote one", "away");
		repo.git({"update-ref", "refs/remotes/origin/alpha", "away"});
		repo.git({"checkout", "--quiet", "-b", "alpha", "master"});
		repo.commit("alpha one", "alpha");
		repo.git({"checkout", "--quiet", "--detach", "master"});
		repo.delete_branch("away");

		var rows = coloured(open(repo.path), {"master", "alpha", "origin/alpha"}, {"alpha:3"});

		assert_cmpuint(colour_of(rows, "alpha one"), CompareOperator.EQ, 3);
		assert_cmpuint(colour_of(rows, "remote one"), CompareOperator.EQ, 3);

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_branch_line_keeps_its_colour_over_a_line_with_no_branch()
{
	try
	{
		var repo = Repo.create();
		repo.commit("base");
		repo.git({"checkout", "--quiet", "-b", "side"});
		repo.commit("side one", "side");
		repo.checkout("master");
		repo.commit("master two");
		repo.git({"checkout", "--quiet", "-b", "beta", "master~1"});
		repo.commit("beta one", "beta");
		repo.checkout("master");
		repo.merge("side");
		repo.delete_branch("side");

		var rows = coloured(open(repo.path), {"master", "beta"}, {"beta:1"});

		assert_cmpuint(colour_of(rows, "beta one"), CompareOperator.EQ, 1);
		assert_cmpuint(colour_of(rows, "side one"), CompareOperator.NE, 1);

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_checkout_puts_its_line_far_left_and_only_that_line_turns_blue()
{
	try
	{
		var repo = Repo.create();
		repo.commit("base");
		repo.git({"checkout", "--quiet", "-b", "beta"});
		repo.commit("beta one", "beta");
		repo.commit("beta two", "beta");
		repo.git({"checkout", "--quiet", "-b", "gamma", "master"});
		repo.commit("gamma one", "gamma");
		repo.git({"checkout", "--quiet", "-b", "alpha", "beta~1"});

		string[] heads = { "master", "alpha", "beta", "gamma" };
		string[] tips = { "base", "beta one", "beta two", "gamma one" };
		string[] blue = { "base", "beta one,base", "beta two,beta one,base", "gamma one,base" };
		var own = new Gee.HashMap<string, uint>();
		own["beta two"] = 1;
		own["beta one"] = 1;
		own["gamma one"] = 2;

		for (var i = 0; i < heads.length; i++)
		{
			repo.checkout(heads[i]);

			var rows = coloured(open(repo.path), {"master", "alpha", "beta", "gamma"});
			var painted = blue_rows(rows).split(",");

			assert_cmpuint(lane_of(rows, tips[i]), CompareOperator.EQ, 0);
			assert_cmpstr(blue_rows(rows), CompareOperator.EQ, blue[i]);

			foreach (var entry in own.entries)
			{
				if (!(entry.key in painted))
				{
					assert_cmpuint(colour_of(rows, entry.key), CompareOperator.EQ, entry.value);
				}
			}
		}

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_detached_or_hidden_checkout_paints_no_line_blue()
{
	try
	{
		var repo = Repo.create();
		repo.commit("base");
		repo.git({"checkout", "--quiet", "-b", "beta"});
		repo.commit("beta one", "beta");

		var rows = coloured(open(repo.path), {"master"});

		assert_cmpstr(blue_rows(rows), CompareOperator.EQ, "");

		repo.git({"checkout", "--quiet", "--detach"});
		rows = coloured(open(repo.path), {"master", "beta"});

		assert_cmpstr(blue_rows(rows), CompareOperator.EQ, "");

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_folded_checked_out_line_is_blue_on_both_sides_of_the_fold()
{
	try
	{
		var repo = Repo.create();
		repo.commit("base");
		repo.branch("side");

		for (var i = 0; i < 60; i++)
		{
			repo.commit("master %d".printf(i));
		}

		repo.checkout("side");
		repo.commit("side one", "side");

		var history = new Settings(Gitrlf.Config.APPLICATION_ID + ".preferences.history");
		history.set_boolean("collapse-inactive-lanes-enabled", true);
		history.set_boolean("mainline-head", false);

		var rows = coloured(open(repo.path), {"master", "side"});
		var ends = 0;
		var starts = 0;

		foreach (var commit in rows)
		{
			foreach (var lane in commit.get_lanes())
			{
				if ((lane.tag & Gitg.LaneTag.END) != 0)
				{
					assert_true(lane.color.is_head);
					ends++;
				}

				if ((lane.tag & Gitg.LaneTag.START) != 0)
				{
					assert_true(lane.color.is_head);
					starts++;
				}
			}
		}

		assert_cmpint(ends, CompareOperator.GT, 0);
		assert_cmpint(starts, CompareOperator.GT, 0);
		assert_cmpstr(blue_rows(rows), CompareOperator.EQ, "side one,base");

		history.reset("collapse-inactive-lanes-enabled");
		history.reset("mainline-head");
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_hidden_line_split_off_another_takes_only_its_own_commits()
{
	try
	{
		var repo = Repo.create();
		repo.stacked();
		var opened = open(repo.path);

		assert_cmpstr(line_subjects(opened, "readme"), CompareOperator.EQ, "readme one");

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_hidden_line_takes_the_lines_that_split_off_it()
{
	try
	{
		var repo = Repo.create();
		repo.stacked();
		var opened = open(repo.path);
		var whole = "tools one,tools two,tools three,readme one,tools four,tools five";

		assert_cmpstr(line_subjects(opened, "tools"), CompareOperator.EQ, whole);
		assert_cmpstr(line_subjects(opened, "pipeline"), CompareOperator.EQ, whole);
		assert_cmpstr(line_subjects(opened, "solver"), CompareOperator.EQ, whole);

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_label_ends_a_run_and_starts_the_next()
{
	try
	{
		var repo = Repo.create();
		repo.commit("one");
		repo.commit("two");
		repo.branch("low");
		repo.commit("three");
		repo.commit("four");
		repo.commit("five");

		assert_cmpstr(runs(open(repo.path), {"master", "low"}), CompareOperator.EQ, "five:four,three;two:one");

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_merge_ends_a_run()
{
	try
	{
		var repo = Repo.create();
		repo.commit("one");
		repo.git({"checkout", "--quiet", "-b", "fix"});
		repo.commit("fix one", "fix");
		repo.checkout("master");
		repo.commit("two");
		repo.merge("fix");
		repo.commit("three");

		assert_cmpstr(runs(open(repo.path), {"master", "fix"}), CompareOperator.EQ, "");

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_run_ends_where_a_line_splits_off()
{
	try
	{
		var repo = Repo.create();
		repo.commit("one");
		repo.commit("two");
		repo.git({"checkout", "--quiet", "-b", "side"});
		repo.commit("side one", "side");
		repo.checkout("master");
		repo.commit("three");
		repo.commit("four");

		assert_cmpstr(runs(open(repo.path), {"master", "side"}), CompareOperator.EQ, "four:three");

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_line_colour_that_changes_is_kept_for_its_branch()
{
	try
	{
		var repo = Repo.create();
		repo.commit("base");
		repo.git({"checkout", "--quiet", "-b", "alpha"});
		repo.commit("alpha one", "alpha");
		repo.git({"checkout", "--quiet", "-b", "beta", "master"});
		repo.commit("beta one", "beta");
		repo.git({"checkout", "--quiet", "--detach", "master"});

		var opened = open(repo.path);
		var known = new Gee.HashMap<string, int>();
		known["alpha"] = 3;
		known["beta"] = 3;

		var colours = new Gitrlf.BranchColours(known, opened.refs);
		var rows = ticked(opened, {"master", "alpha", "beta"}, colours);

		assert_true(colours.keep());
		assert_cmpint(colours.of_branch("alpha"), CompareOperator.NE, colours.of_branch("beta"));
		assert_cmpuint(colour_of(rows, "alpha one"), CompareOperator.EQ, colours.of_branch("alpha"));
		assert_cmpuint(colour_of(rows, "beta one"), CompareOperator.EQ, colours.of_branch("beta"));

		var lower = first_of(rows, "alpha one", "beta one") == "alpha one" ? "beta" : "alpha";
		var kept = colours.of_branch(lower);

		rows = ticked(opened, {"master", lower}, colours);

		assert_false(colours.keep());
		assert_cmpuint(colour_of(rows, lower + " one"), CompareOperator.EQ, kept);

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_line_with_no_branch_does_not_share_a_colour_with_a_line_it_joins()
{
	try
	{
		var repo = Repo.create();
		repo.commit("zero");
		repo.commit("one");
		repo.git({"checkout", "--quiet", "-b", "alpha"});
		repo.commit("alpha one", "alpha");
		repo.commit("alpha two", "alpha");
		repo.git({"checkout", "--quiet", "-b", "gamma", "master~1"});
		repo.commit("gamma one", "gamma");
		repo.git({"checkout", "--quiet", "-b", "beta", "alpha~1"});
		repo.commit("beta one", "beta");
		repo.git({"tag", "beta-tip", "beta"});
		repo.git({"checkout", "--quiet", "--detach", "master"});
		repo.delete_branch("beta");

		var rows = coloured(open(repo.path), {"master", "alpha", "beta-tip", "gamma"}, {"alpha:0", "gamma:5"});

		assert_cmpuint(colour_of(rows, "alpha two"), CompareOperator.EQ, 0);
		assert_cmpuint(colour_of(rows, "gamma one"), CompareOperator.EQ, 5);
		assert_cmpuint(colour_of(rows, "beta one"), CompareOperator.NE, 0);

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_line_with_no_branch_does_not_share_a_colour_with_the_line_beside_it()
{
	try
	{
		var repo = Repo.create();
		repo.commit("zero");
		repo.git({"checkout", "--quiet", "-b", "gamma"});
		repo.commit("gamma one", "gamma");
		repo.git({"checkout", "--quiet", "-b", "alpha", "master"});
		repo.commit("alpha one", "alpha");
		repo.commit("alpha two", "alpha");
		repo.git({"checkout", "--quiet", "-b", "beta", "alpha~1"});
		repo.commit("beta one", "beta");
		repo.git({"tag", "gamma-tip", "gamma"});
		repo.checkout("master");
		repo.delete_branch("gamma");

		var rows = coloured(open(repo.path), {"master", "alpha", "beta", "gamma-tip"}, {"alpha:5", "beta:0"});

		assert_cmpuint(colour_of(rows, "beta one"), CompareOperator.EQ, 0);
		assert_cmpuint(colour_of(rows, "alpha two"), CompareOperator.EQ, 5);
		assert_cmpuint(colour_of(rows, "gamma one"), CompareOperator.NE, 0);

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_remote_copy_ahead_keeps_its_colour_above_the_blue_line()
{
	try
	{
		var repo = Repo.create();
		repo.commit("base");
		repo.git({"checkout", "--quiet", "-b", "alpha"});
		repo.commit("alpha one", "alpha");
		repo.git({"checkout", "--quiet", "-b", "away"});
		repo.commit("remote one", "away");
		repo.commit("remote two", "away");
		repo.git({"update-ref", "refs/remotes/origin/alpha", "away"});
		repo.checkout("alpha");
		repo.delete_branch("away");

		var rows = coloured(open(repo.path), {"master", "alpha", "origin/alpha"}, {"alpha:3"});

		assert_cmpstr(blue_rows(rows), CompareOperator.EQ, "alpha one,base");
		assert_cmpuint(colour_of(rows, "remote two"), CompareOperator.EQ, 3);
		assert_cmpuint(colour_of(rows, "remote one"), CompareOperator.EQ, 3);

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_a_remote_copy_with_its_own_line_keeps_its_colour()
{
	try
	{
		var repo = Repo.create();
		repo.commit("base");
		repo.git({"checkout", "--quiet", "-b", "away"});
		repo.commit("remote one", "away");
		repo.git({"update-ref", "refs/remotes/origin/alpha", "away"});
		repo.git({"checkout", "--quiet", "-b", "alpha", "master"});
		repo.commit("alpha one", "alpha");
		repo.delete_branch("away");

		var rows = coloured(open(repo.path), {"master", "alpha", "origin/alpha"}, {"alpha:3"});

		var blue = blue_rows(rows).split(",");

		assert_true("alpha one" in blue);
		assert_false("remote one" in blue);
		assert_cmpuint(colour_of(rows, "remote one"), CompareOperator.EQ, 3);

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_commits_a_ticked_branch_shares_with_an_unticked_one_are_drawn()
{
	try
	{
		var repo = Repo.create();
		repo.branched();

		var opened = open(repo.path);
		var shown = subjects(opened.history.tick(tips(opened, {"master"}), {}));

		assert_true("fix one" in shown);
		assert_true("fix two" in shown);

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_count_is_rows_of_commits()
{
	try
	{
		var repo = Repo.create();
		repo.branched();

		var opened = open(repo.path);

		assert_cmpint(opened.history.size, CompareOperator.EQ, int.parse(repo.git({"rev-list", "--count", "--all"}).strip()));
		assert_cmpint(opened.history.tick(tips(opened, {"feature/scan"}), {}).length, CompareOperator.EQ, 3);

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_graph_lines_join_from_row_to_row()
{
	try
	{
		var repo = Repo.create();
		repo.branched();

		var opened = open(repo.path);
		var rows = opened.history.tick(tips(opened, {"master", "feature/scan", "fix/stamp", "origin/master", "v1"}), {});

		foreach (var lane in rows[0].get_lanes())
		{
			assert_cmpint((int)lane.from.length(), CompareOperator.EQ, 0);
		}

		for (var i = 0; i + 1 < rows.length; i++)
		{
			var above = rows[i].get_lanes().length();
			var arriving = new Gee.HashSet<int>();

			foreach (var lane in rows[i + 1].get_lanes())
			{
				foreach (var from in lane.from)
				{
					assert_cmpint(from, CompareOperator.LT, (int)above);
					arriving.add(from);
				}
			}

			var index = 0;

			foreach (var lane in rows[i].get_lanes())
			{
				var ends = (lane.tag & Gitg.LaneTag.END) != 0;
				var root = index == rows[i].mylane && rows[i].get_parents().size == 0;

				if (!ends && !root)
				{
					assert_true(arriving.contains(index));
				}

				index++;
			}

			assert_cmpuint(rows[i].mylane, CompareOperator.LT, above);
		}

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_lanes_are_gitgs()
{
	try
	{
		var repo = Repo.create();
		repo.branched();
		repo.checkout("feature/scan");

		var opened = open(repo.path);
		var mainline = Gitrlf.History.mainline(opened.repository, true);

		string[] ticks = {
			"master,feature/scan,fix/stamp,origin/master,v1",
			"feature/scan",
			"fix/stamp",
			"v1",
			"master",
		};

		foreach (var names in ticks)
		{
			var chosen = tips(opened, names.split(","));
			var ours = lanes_of(opened.history.tick(chosen, mainline));
			var gitgs = lanes_of(gitg_rows(opened.repository, chosen, mainline, Ggit.SortMode.TOPOLOGICAL | Ggit.SortMode.TIME));

			assert_cmpstr(ours, CompareOperator.EQ, gitgs);
		}

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_long_history_folds_a_lane()
{
	try
	{
		var repo = Repo.create();
		repo.commit("base");
		repo.branch("side");

		for (var i = 0; i < 60; i++)
		{
			repo.commit("master %d".printf(i));
		}

		repo.checkout("side");
		repo.commit("side one", "side");
		repo.checkout("master");

		var history = new Settings(Gitrlf.Config.APPLICATION_ID + ".preferences.history");
		history.set_boolean("collapse-inactive-lanes-enabled", true);

		var opened = open(repo.path);
		var chosen = tips(opened, {"master", "side"});
		var mainline = Gitrlf.History.mainline(opened.repository, true);
		var rows = opened.history.tick(chosen, mainline);
		var folded = false;

		foreach (var commit in rows)
		{
			foreach (var lane in commit.get_lanes())
			{
				folded = folded || (lane.tag & Gitg.LaneTag.END) != 0;
			}
		}

		assert_true(folded);
		assert_cmpstr(lanes_of(rows), CompareOperator.EQ,
		              lanes_of(gitg_rows(opened.repository, chosen, mainline, Ggit.SortMode.TOPOLOGICAL | Ggit.SortMode.TIME)));

		history.reset("collapse-inactive-lanes-enabled");
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_mainline_is_the_checked_out_branch_only()
{
	try
	{
		var repo = Repo.create();
		repo.branched();
		repo.checkout("feature/scan");

		var opened = open(repo.path);
		var head = repo.git({"rev-parse", "HEAD"}).strip();
		var master = repo.git({"rev-parse", "master"}).strip();

		assert_cmpstr(ids(Gitrlf.History.mainline(opened.repository, true)), CompareOperator.EQ, head);
		assert_cmpstr(ids(Gitrlf.History.mainline(opened.repository, false)), CompareOperator.EQ, "");

		repo.git({"config", "init.defaultBranch", "master"});
		repo.git({"config", "gitg.mainline", "refs/heads/fix/stamp,refs/heads/master"});
		assert_cmpstr(ids(Gitrlf.History.mainline(opened.repository, true)), CompareOperator.EQ, head);

		repo.checkout("master");
		assert_cmpstr(ids(Gitrlf.History.mainline(opened.repository, true)), CompareOperator.EQ, master);

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_merge_sends_a_line_to_each_parent()
{
	try
	{
		var repo = Repo.create();
		repo.branched();

		var opened = open(repo.path);
		var rows = opened.history.tick(tips(opened, {"master"}), {});
		var found = false;

		for (var i = 0; i + 1 < rows.length; i++)
		{
			if (rows[i].get_parents().size != 2)
			{
				continue;
			}

			var lines = 0;

			foreach (var lane in rows[i + 1].get_lanes())
			{
				foreach (var from in lane.from)
				{
					if (from == rows[i].mylane)
					{
						lines++;
					}
				}
			}

			assert_cmpint(lines, CompareOperator.EQ, 2);
			found = true;
		}

		assert_true(found);

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_only_commits_that_a_ticked_ref_reaches_are_drawn()
{
	try
	{
		var repo = Repo.create();
		repo.branched();

		var opened = open(repo.path);
		var mainline = Gitrlf.History.mainline(opened.repository, true);

		assert_false("feature one" in subjects(opened.history.tick(tips(opened, {"master"}), mainline)));
		assert_cmpstr(subjects(opened.history.tick(tips(opened, {"feature/scan"}), mainline)), CompareOperator.EQ,
		              "feature one,base two,base one");

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_order_is_git_logs()
{
	try
	{
		var repo = Repo.create();
		repo.branched();

		var opened = open(repo.path);
		var rows = opened.history.tick(tips(opened, {"master", "feature/scan", "fix/stamp", "origin/master", "v1"}), {});
		var ours = new string[0];

		foreach (var commit in rows)
		{
			ours += commit.get_id().to_string();
		}

		var theirs = repo.git({"log", "--date-order", "--format=%H", "--branches", "--remotes", "--tags"}).strip();

		assert_cmpstr(string.joinv("\n", ours), CompareOperator.EQ, theirs);

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_refs_that_hold_a_commit_are_those_of_git()
{
	try
	{
		var repo = Repo.create();
		repo.branched();

		var opened = open(repo.path);

		foreach (var line in repo.git({"log", "--all", "--format=%H"}).strip().split("\n"))
		{
			var id = new Ggit.OId.from_string(line);
			var names = new Gee.ArrayList<string>();
			var expected = new Gee.ArrayList<string>();

			foreach (var reference in opened.history.refs_holding(id, opened.refs))
			{
				names.add(reference.name);
			}

			foreach (var name in repo.git({"for-each-ref", "--contains", line, "--format=%(refname)", "refs/heads", "refs/remotes", "refs/tags"}).strip().split("\n"))
			{
				expected.add(name);
			}

			names.sort();
			expected.sort();

			assert_cmpstr(string.joinv(",", names.to_array()), CompareOperator.EQ, string.joinv(",", expected.to_array()));
		}

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_shallow_boundary_ends_the_history()
{
	try
	{
		var repo = Repo.create();
		repo.commit("one");
		repo.commit("two");
		repo.git({"clone", "--quiet", "--depth", "1", "file://" + repo.path.get_path(), "shallow"});

		var opened = open(repo.path.get_child("shallow"));
		var rows = opened.history.tick(tips(opened, {"master"}), {});

		assert_cmpstr(subjects(rows), CompareOperator.EQ, "two");
		assert_cmpint(opened.history.size, CompareOperator.EQ, 1);
		assert_cmpint(opened.history.parents_of(rows[0]).length, CompareOperator.EQ, 0);

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_checked_out_line_has_nothing_to_hide()
{
	try
	{
		var repo = Repo.create();
		repo.stacked();
		var opened = open(repo.path);

		assert_cmpstr(line_subjects(opened, "master"), CompareOperator.EQ, "");

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_checked_out_line_is_blue_from_its_commit_down()
{
	try
	{
		var repo = Repo.create();
		repo.commit("base");
		repo.commit("master two");
		repo.git({"checkout", "--quiet", "-b", "feature"});
		repo.commit("feature one", "feature");

		var rows = coloured(open(repo.path), {"master", "feature"}, {"feature:4"});

		assert_cmpstr(blue_rows(rows), CompareOperator.EQ, "feature one,master two,base");

		repo.checkout("master");
		rows = coloured(open(repo.path), {"master", "feature"}, {"feature:4"});

		assert_cmpstr(blue_rows(rows), CompareOperator.EQ, "master two,base");
		assert_cmpuint(colour_of(rows, "feature one"), CompareOperator.EQ, 4);

		repo.git({"checkout", "--quiet", "-b", "fresh", "master"});
		rows = coloured(open(repo.path), {"master", "feature", "fresh"}, {"feature:4"});

		assert_cmpstr(blue_rows(rows), CompareOperator.EQ, "master two,base");
		assert_cmpuint(colour_of(rows, "feature one"), CompareOperator.EQ, 4);

		var history = new Settings(Gitrlf.Config.APPLICATION_ID + ".preferences.history");
		history.set_boolean("mainline-head", false);

		rows = coloured(open(repo.path), {"master", "feature", "fresh"}, {"feature:4"});

		assert_cmpuint(lane_of(rows, "feature one"), CompareOperator.EQ, lane_of(rows, "master two"));
		assert_cmpstr(blue_rows(rows), CompareOperator.EQ, "master two,base");
		assert_cmpuint(colour_of(rows, "feature one"), CompareOperator.EQ, 4);

		history.reset("mainline-head");
		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_the_stretch_above_the_checked_out_commit_keeps_the_colour_that_leads_in()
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

		var rows = coloured(open(repo.path), {"master", "feature", "fix"}, {"feature:4", "fix:1"});

		assert_cmpstr(subjects(rows), CompareOperator.EQ, "add parser,tidy docs,fix typo,initial");
		assert_cmpuint(lane_of(rows, "fix typo"), CompareOperator.EQ, 0);
		assert_cmpuint(lane_of(rows, "tidy docs"), CompareOperator.EQ, 1);
		assert_cmpstr(colour_at(rows, "tidy docs", 0), CompareOperator.EQ, "4");
		assert_cmpstr(blue_rows(rows), CompareOperator.EQ, "fix typo,initial");
		assert_cmpuint(colour_of(rows, "add parser"), CompareOperator.EQ, 4);

		repo.git({"checkout", "--quiet", "--detach", "master"});
		rows = coloured(open(repo.path), {"master", "feature", "fix"}, {"feature:4", "fix:1"});

		assert_cmpuint(lane_of(rows, "fix typo"), CompareOperator.EQ, 0);
		assert_cmpstr(colour_at(rows, "tidy docs", 0), CompareOperator.EQ, "4");
		assert_cmpstr(blue_rows(rows), CompareOperator.EQ, "");

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_ticking_does_not_read_the_repository_again()
{
	try
	{
		var repo = Repo.create();
		repo.branched();

		var opened = open(repo.path);
		var moved = repo.path.get_parent().get_child(repo.path.get_basename() + "-moved");

		repo.path.move(moved, FileCopyFlags.NONE);

		var shown = subjects(opened.history.tick(tips(opened, {"master", "feature/scan"}), {}));

		moved.move(repo.path, FileCopyFlags.NONE);

		assert_true("feature one" in shown);
		assert_true("master four" in shown);

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_topological_order_keeps_children_above_parents()
{
	try
	{
		var repo = Repo.create();
		repo.branched();
		repo.checkout("feature/scan");
		repo.commit("feature two", "feature");
		repo.checkout("master");
		repo.git({"commit", "--quiet", "--allow-empty", "--date=@1", "-m", "old date on top"});

		var timed = open(repo.path, false);
		var topological = open(repo.path, true);
		var all = "master,feature/scan,fix/stamp,origin/master,v1".split(",");
		var rows = topological.history.tick(tips(topological, all), {});
		var seen = new Gee.HashSet<string>();

		foreach (var commit in rows)
		{
			foreach (var parent in topological.history.parents_of(commit))
			{
				assert_false(seen.contains(parent.to_string()));
			}

			seen.add(commit.get_id().to_string());
		}

		assert_cmpint(rows.length, CompareOperator.EQ, timed.history.tick(tips(timed, all), {}).length);

		repo.remove();

		var interleaved = Repo.create();
		interleaved.commit("base");
		interleaved.commit("master one");
		interleaved.git({"checkout", "--quiet", "-b", "side", "master~1"});
		interleaved.commit("side one", "side");
		interleaved.commit("side two", "side");
		interleaved.checkout("master");
		interleaved.commit("master two");

		var by_time = open(interleaved.path, false);
		var by_parents = open(interleaved.path, true);
		string[] both = {"master", "side"};

		assert_cmpstr(subjects(by_time.history.tick(tips(by_time, both), {})), CompareOperator.EQ, "master two,side two,side one,master one,base");
		assert_cmpstr(subjects(by_parents.history.tick(tips(by_parents, both), {})), CompareOperator.NE, "master two,side two,side one,master one,base");

		interleaved.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_two_branch_lines_side_by_side_do_not_share_a_colour()
{
	try
	{
		var repo = Repo.create();
		repo.commit("zero");
		repo.commit("one");
		repo.commit("two");
		repo.git({"checkout", "--quiet", "-b", "alpha", "master~2"});
		repo.commit("alpha one", "alpha");
		repo.git({"checkout", "--quiet", "-b", "beta", "master~1"});
		repo.commit("beta one", "beta");
		repo.checkout("master");

		var rows = coloured(open(repo.path), {"master", "alpha", "beta"}, {"alpha:3", "beta:3"});
		var upper = first_of(rows, "alpha one", "beta one");
		var lower = upper == "alpha one" ? "beta one" : "alpha one";

		assert_cmpuint(colour_of(rows, upper), CompareOperator.EQ, 3);
		assert_cmpuint(colour_of(rows, lower), CompareOperator.NE, 3);

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static void test_two_branch_lines_two_places_apart_do_not_share_a_colour()
{
	try
	{
		var repo = Repo.create();
		repo.commit("base");
		repo.git({"checkout", "--quiet", "-b", "beta"});
		repo.commit("beta one", "beta");
		repo.commit("beta two", "beta");
		repo.git({"checkout", "--quiet", "-b", "gamma", "beta~1"});
		repo.commit("gamma one", "gamma");
		repo.git({"checkout", "--quiet", "-b", "alpha", "master"});
		repo.commit("alpha one", "alpha");
		repo.git({"checkout", "--quiet", "--detach", "master"});

		var rows = coloured(open(repo.path), {"master", "alpha", "beta", "gamma"}, {"alpha:3", "beta:3", "gamma:5"});

		assert_cmpuint(colour_of(rows, "alpha one"), CompareOperator.EQ, 3);
		assert_cmpuint(colour_of(rows, "gamma one"), CompareOperator.EQ, 5);
		assert_cmpuint(colour_of(rows, "beta two"), CompareOperator.NE, 3);

		repo.remove();
	}
	catch (Error e)
	{
		Test.fail_printf("%s", e.message);
	}
}

private static Gitg.Commit[] ticked(Opened opened, string[] shorts, Gitrlf.BranchColours colours)
{
	var ticks = new Gee.HashSet<string>();

	foreach (var reference in opened.refs)
	{
		if (reference.short_name in shorts)
		{
			ticks.add(reference.name);
		}
	}

	var mainline = new Settings(Gitrlf.Config.APPLICATION_ID + ".preferences.history").get_boolean("mainline-head");

	return opened.history.tick(tips(opened, shorts), Gitrlf.History.mainline(opened.repository, mainline), colours.of_tips(opened.refs, ticks), colours.head_of(ticks));
}

private static Ggit.OId[] tips(Opened opened, string[] shorts)
{
	var ret = new Ggit.OId[0];

	foreach (var reference in opened.refs)
	{
		foreach (var name in shorts)
		{
			if (reference.short_name == name)
			{
				ret += reference.target;
			}
		}
	}

	return ret;
}

}
