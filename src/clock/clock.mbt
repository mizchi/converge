///|
/// Lamport logical clock
pub(all) struct LamportClock {
  mut counter : Int32
}

///|
pub fn LamportClock::new() -> LamportClock {
  { counter: 0, }
}

///|
/// Increment and return the new counter value
pub fn LamportClock::tick(self : LamportClock) -> Int32 {
  self.counter += 1
  self.counter
}

///|
/// Merge with a remote timestamp: max(local, remote) + 1
pub fn LamportClock::merge(self : LamportClock, remote : Int32) -> Unit {
  if remote > self.counter {
    self.counter = remote
  }
  self.counter += 1
}
