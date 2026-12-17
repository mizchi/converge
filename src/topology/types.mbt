// Topology simulation types

///|
let tick_ms = 16

///|
pub(all) struct PingConfig {
  ping_ms : Int32
  count : Int32
}

///|
pub(all) struct SimConfig {
  num_peers : Int32
  ticks : Int32
  ping_config : Array[PingConfig]
  write_interval : Int32 // write every N ticks (1 = every tick)
  namespaces : Array[String]
}

///|
pub(all) struct GossipConfig {
  base : SimConfig
  fanout : Int32
  max_hops : Int32
}

///|
pub(all) struct FilteredStarConfig {
  base : SimConfig
  subscriptions : Map[Int32, Array[String]]
}

///|
pub(all) struct PartitionConfig {
  base : SimConfig
  partition_at_tick : Int32
  reconnect_at_tick : Int32
  partitioned_peers : Array[Int32]
}

///|
#derive(Debug)
pub(all) struct TickMetrics {
  tick : Int32
  total_messages_sent : Int32
  inconsistent_pairs : Int32
  total_entries : Int32
}

///|
#derive(Debug)
pub(all) struct SimResult {
  topology_name : String
  convergence_tick : Int32 // first tick where all peers agree (-1 if never)
  total_messages : Int32
  per_tick : Array[TickMetrics]
}

///|
pub(all) struct SimNode {
  id : String
  peer_id : @types.PeerId
  store : @ephemeral.EphemeralStore
}

///|
pub fn SimNode::new(id : String) -> SimNode {
  { id, peer_id: @types.PeerId(id), store: @ephemeral.EphemeralStore::new(), }
}

// Xorshift32 PRNG (re-implemented to avoid priv access to ephemeral's Rng)

///|
pub(all) struct Rng {
  mut state : Int32
}

///|
pub fn Rng::new(seed : Int32) -> Rng {
  { state: if seed == 0 { 1 } else { seed }, }
}

///|
pub fn Rng::next(self : Rng) -> Int32 {
  let mut x = self.state
  x = x ^ (x << 13)
  x = x ^ (x >> 17)
  x = x ^ (x << 5)
  self.state = x
  if x < 0 {
    -x
  } else {
    x
  }
}

///|
pub fn Rng::next_bound(self : Rng, bound : Int32) -> Int32 {
  self.next() % bound
}

// One-way network pipe with configurable delay

///|
struct InFlightPacket {
  arrival_tick : Int32
  entries : Array[(String, String, @ephemeral.EphemeralEntry)]
}

///|
pub(all) struct NetPipe {
  delay_ticks : Int32
  queue : Array[InFlightPacket]
}

///|
pub fn NetPipe::new(ping_ms : Int32) -> NetPipe {
  let delay = ping_ms / 2 / tick_ms
  let delay = if ping_ms > 0 && delay == 0 { 1 } else { delay }
  { delay_ticks: delay, queue: [], }
}

///|
/// Enqueue specific entries for delivery after delay
pub fn NetPipe::send_entries(
  self : NetPipe,
  current_tick : Int32,
  entries : Array[(String, String, @ephemeral.EphemeralEntry)],
) -> Unit {
  if entries.length() > 0 {
    self.queue.push({ arrival_tick: current_tick + self.delay_ticks, entries, })
  }
}

///|
/// Enqueue a full snapshot of specified namespaces
pub fn NetPipe::send_snapshot(
  self : NetPipe,
  current_tick : Int32,
  src : @ephemeral.EphemeralStore,
  namespaces : Array[String],
) -> Unit {
  let entries : Array[(String, String, @ephemeral.EphemeralEntry)] = []
  for ns in namespaces {
    let ns_entries = src.get_all(ns)
    for key, entry in ns_entries {
      entries.push((ns, key, entry))
    }
  }
  self.send_entries(current_tick, entries)
}

///|
/// Deliver all arrived packets. Returns number of merges applied.
pub fn NetPipe::receive(
  self : NetPipe,
  current_tick : Int32,
  dst : @ephemeral.EphemeralStore,
) -> Int32 {
  let mut merged = 0
  let remaining : Array[InFlightPacket] = []
  for pkt in self.queue {
    if pkt.arrival_tick <= current_tick {
      for entry in pkt.entries {
        let (ns, key, e) = entry
        if dst.merge(ns, key, e) {
          merged += 1
        }
      }
    } else {
      remaining.push(pkt)
    }
  }
  self.queue.clear()
  for p in remaining {
    self.queue.push(p)
  }
  merged
}
