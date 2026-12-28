# Local files and recovery

Use a trusted directory and identify who owns the file and who can write concurrently. Pick the least costly guarantee the task needs. Confirm method contracts with `blood show --docs std.sys.Fs.write_atomic std.sys.Fs.write_durable std.sys.Fs.read_regular_bounded`.

| Requirement | Approach |
|---|---|
| Read a small config or resume token | Bound bytes before decoding. Distinguish absence, denied access, oversize, malformed text and invalid fields. Treat damaged state as a recovery case. |
| Refuse a symlink at the final component | `std.sys.Fs.read_regular_bounded_nofollow` can do this. Validate ancestor directories separately. |
| Replace without showing a partial write | `std.sys.Fs.write_atomic` uses an exclusive temporary sibling and rename on the checked version. It does not promise a disk flush. |
| Survive power loss | Inspect `std.sys.Fs.write_durable` and the target's sync semantics. A directory flush can fail after the rename. Reopen and reconcile before retrying. |
| Multiple writers | Serialize the full read, compare, write and verification sequence, or use a database transaction with a version condition. A rename alone cannot detect a competing commit. |

## Exercise a checkpoint

The [library](../examples/checkpoint/lib.blood) advances an **existing** import checkpoint for one serialized writer. It checks the current revision and offset, rejects backwards movement and revision overflow, then reads the replacement back and compares the decoded value. It never invents a fresh checkpoint on a read failure. A failed read after the rename leaves the outcome uncertain. Inspect the current state before issuing the operation again.

The [tests](../examples/checkpoint/lib_tests.blood) use memory for deterministic failures and an owned temporary directory for an actual file replacement and reopen. Keep recovery fixtures away from user state. For real deployment also check permissions after replacement, locked files and the relevant filesystem. Do not infer crash durability or concurrent safety from a successful read-back.

The [verified writer workflow](https://github.com/build-on-blood/blood-skills/blob/main/skills/blood-verified-writer/SKILL.md) motivates checking the saved value. The [Windows testing guide](https://github.com/dest92/ezcleaner/blob/0999923b4eb88e32f84a9d68b5de9988c047e055/.claude/skills/blood-testing/SKILL.md) separates in-memory behavior from OS behavior. Check the pinned compiler for the exact file operations.
