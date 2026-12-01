///|
/// Unique identifier for a peer (node) in the distributed system.
/// Used in both the Durable Layer (event authorship) and the Ephemeral Layer
/// (LWW tiebreaking).
#derive(Eq, Compare, Hash, Debug)
pub(all) struct PeerId(String)

///|
pub extend PeerId with Compare::{compare}

///|
/// Globally unique event identifier: (peer, counter) pair.
/// Each peer maintains a monotonically increasing counter.
#derive(Eq, Compare, Hash, Debug)
pub(all) struct EventId {
  peer : PeerId
  counter : Int32
}

///|
/// Lightweight JSON-like value for DB cell contents.
/// Kept intentionally flat (no nested objects/arrays) to simplify
/// conflict resolution at the column level.
#derive(Eq, Debug)
pub(all) enum Value {
  Null
  Bool(Bool)
  Int(Int32)
  Float(Double)
  Str(String)
}

///|
/// Row-level operation in the Durable Layer.
/// Insert creates a row with initial column values,
/// Update modifies a single column, Delete removes the entire row.
#derive(Eq, Debug)
pub(all) enum RowOp {
  Insert(tbl~ : String, row_id~ : String, values~ : Array[(String, Value)])
  Update(tbl~ : String, row_id~ : String, col~ : String, value~ : Value)
  Delete(tbl~ : String, row_id~ : String)
}

///|
/// A single event in the causal event graph (Durable Layer).
/// Carries its causal dependencies (deps) and a Lamport timestamp
/// for total ordering during conflict resolution.
#derive(Eq, Debug)
pub(all) struct Event {
  id : EventId
  deps : Array[EventId]
  lamport : Int32
  op : RowOp
}

///|
/// Run-length encoded consecutive events from the same peer.
/// Used for efficient network transfer and storage — consecutive
/// same-peer events with sequential counters/lamport are compressed
/// into a single run.
#derive(Eq, Debug)
pub(all) struct EventRun {
  peer : PeerId
  counter_start : Int32
  lamport_start : Int32
  deps : Array[EventId]
  ops : Array[RowOp]
}
