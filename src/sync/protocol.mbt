///|
/// Push request: client sends events to server
#derive(Debug)
pub(all) struct PushRequest {
  peer_id : @types.PeerId
  events : Array[@types.EventRun]
  frontier : Array[@types.EventId]
}

///|
/// Pull request: client asks for events after known state
#derive(Debug)
pub(all) struct PullRequest {
  peer_id : @types.PeerId
  known_peers : Map[@types.PeerId, Int32]
}

///|
/// Pull response: server returns events and its frontier
#derive(Debug)
pub(all) struct PullResponse {
  events : Array[@types.EventRun]
  server_frontier : Array[@types.EventId]
  has_more : Bool
}
