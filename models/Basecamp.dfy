// What the Work pane and the work scripts know about Basecamp 2's records, in one place: both
// models include this file (models/WorkPane.dfy, models/WorkData.dfy). Hand-written Dafny. A fact
// here is about the API, not about the pane, so it belongs in augur-formal's `Basecamp2Api`, which
// models only the API's paths and paging today; it moves there when that model states it.

module Basecamp {
  // Basecamp 2 does not destroy a deleted todo: it moves it to the trash, and `get_todo` still
  // returns it, with `"trashed": true` and `"completed": false` (seen in use, 2026-12-21, GH #102:
  // a todo deleted by its creator two minutes after creating it). A todo has left the work when it
  // is completed or trashed.
  predicate TodoClosed(completed: bool, trashed: bool) { completed || trashed }

  // GH102: a deleted todo is closed, though it is not completed.
  lemma TrashedTodoIsClosed()
    ensures TodoClosed(false, true)
    ensures TodoClosed(true, false) && TodoClosed(true, true)
    ensures !TodoClosed(false, false)
  {
  }
}
