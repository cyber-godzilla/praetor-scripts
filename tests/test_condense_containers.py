"""Behavior tests for the public condense_containers mode."""

from __future__ import annotations

import re
import unittest
from pathlib import Path

from lupa import LuaRuntime


ROOT = Path(__file__).resolve().parents[1]


def wildcard_match(pattern: str, text: str) -> bool:
    anchored_start = pattern.startswith("^")
    anchored_end = pattern.endswith("$")
    if anchored_start:
        pattern = pattern[1:]
    if anchored_end:
        pattern = pattern[:-1]
    regex = re.escape(pattern).replace(r"\*", ".*").replace(r"\?", ".")
    if anchored_start:
        regex = "^" + regex
    if anchored_end:
        regex += "$"
    return re.search(regex, text) is not None


class CondenseHarness:
    def __init__(self, *args: str):
        self.lua = LuaRuntime(unpack_returned_tuples=True)
        self.commands: list[str] = []
        self.logs: list[str] = []
        self.notifications: list[tuple[str, str]] = []
        self.mode_changes: list[str] = []
        self.state_values = {}
        self.timers = {}
        self.next_timer = 1

        state = self.lua.table()
        state.get = lambda key: self.state_values.get(key)
        state.set = lambda key, value: self.state_values.__setitem__(key, value)

        globals_ = self.lua.globals()
        globals_.state = state
        globals_.send = lambda command, _delay=None: self.commands.append(command)
        globals_.log = self.logs.append
        globals_.notify = lambda title, message: self.notifications.append((title, message))
        globals_.set_mode = lambda mode, *_args: self.mode_changes.append(mode)
        globals_.praetor_script = lambda *_args: None
        globals_.set_timeout = self._set_timeout
        globals_.clear_timer = lambda timer_id: self.timers.pop(timer_id, None)
        globals_.package.path = f"{ROOT}/?.lua;" + globals_.package.path

        self.mode = self.lua.eval("require('condense_containers')")[0]
        self.mode.on_start(self.lua.table_from(args))

    def _set_timeout(self, callback, _delay):
        timer_id = self.next_timer
        self.next_timer += 1
        self.timers[timer_id] = callback
        return timer_id

    def fire_timer(self):
        timer_id = max(self.timers)
        callback = self.timers.pop(timer_id)
        callback()

    def process(self, text: str) -> bool:
        for reaction in self.mode.reactions.values():
            patterns = reaction.match
            if isinstance(patterns, str):
                matched = wildcard_match(patterns, text)
            else:
                matched = any(wildcard_match(pattern, text) for pattern in patterns.values())
            if not matched:
                continue
            condition = reaction.condition
            if condition is not None and not condition():
                continue
            reaction.action(text)
            return True
        return False

    def match_rows(self, *rows: str):
        self.process("Matching sack")
        self.process("You see:")
        self.process(" Object                                  Location")
        for row in rows:
            self.process(row)
        self.fire_timer()


class CondenseContainersTests(unittest.TestCase):
    def test_uses_only_containers_at_the_first_location(self):
        h = CondenseHarness("sack")
        self.assertEqual(h.commands, ["match sack"])

        h.match_rows(
            " 1.  A large sack                                      a cleverly constructed",
            " 2.  A large sack                                      a cleverly constructed",
            " 3.  A tattered large sack                             a cleverly constructed",
            " 4.  A multi-colored doeskin large sack                Gwyneira",
        )

        self.assertEqual(h.commands[-1], "empty 3 sack into 1 sack")

        h.process("You empty the contents of a tattered large sack into a large sack.")
        self.assertEqual(h.commands[-1], "inhand")
        h.process("You are holding nothing in your right hand and nothing in your left hand.")
        self.assertEqual(h.commands[-1], "empty 2 sack into 1 sack")

        h.process("You empty some of the contents of a large sack into a large sack.")
        h.process("Not everything in a large sack was able to fit in a large sack.")
        self.assertEqual(h.commands[-1], "inhand")
        h.process("You are holding nothing in your right hand and nothing in your left hand.")

        self.assertEqual(
            h.notifications[-1],
            ("Completed", "condense_containers finished: 3 sack containers before, 2 now"),
        )
        self.assertEqual(h.mode_changes[-1], "disable")

    def test_retries_same_source_in_the_next_destination(self):
        h = CondenseHarness("sack")
        h.match_rows(
            " 1.  A sack                                             the room",
            " 2.  A sack                                             the room",
            " 3.  A sack                                             the room",
            " 4.  A sack                                             the room",
        )
        self.assertEqual(h.commands[-1], "empty 4 sack into 1 sack")

        h.process("Not everything in a sack was able to fit in a sack.")
        h.process("You are holding nothing in your right hand and nothing in your left hand.")

        self.assertEqual(h.commands[-1], "empty 4 sack into 2 sack")

    def test_zero_matches_finishes_with_counts(self):
        h = CondenseHarness("sack")
        h.fire_timer()

        self.assertEqual(
            h.notifications[-1],
            ("Completed", "condense_containers finished: 0 sack containers before, 0 now"),
        )
        self.assertEqual(h.mode_changes[-1], "disable")

    def test_item_is_required(self):
        h = CondenseHarness()

        self.assertEqual(h.commands, [])
        self.assertIn("requires an item", h.logs[-1])
        self.assertEqual(h.mode_changes[-1], "disable")


if __name__ == "__main__":
    unittest.main()
