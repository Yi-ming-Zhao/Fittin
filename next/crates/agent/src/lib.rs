//! `fittin-agent`: the assistant, without its network and without the training data.
//!
//! The lifter connects a model of their own: any service with an OpenAI-compatible
//! `/chat/completions`. This crate decides what is sent there and reads what comes back;
//! the app only carries the bytes, and `fittin-api` answers the tools from the store.
//!
//! * [`provider`]: the address, the model, and what a test of the connection showed.
//! * [`message`]: a conversation as it is kept.
//! * [`proposal`]: a change the model proposed.
//! * [`tools`]: what the model can ask for. Nothing here changes data: a tool either reads,
//!   or proposes a change that waits for the lifter.
//! * [`request`]: the body of a request.
//! * [`stream`]: the answer, piece by piece.
//! * [`context`]: a long conversation made to fit into what the model can read.
//! * [`markdown`]: the text of an answer as blocks a screen can draw.

pub mod context;
pub mod markdown;
pub mod message;
pub mod proposal;
pub mod provider;
pub mod request;
pub mod stream;
pub mod tools;

pub use message::{Answer, Call, End, Message, Outcome, Said, Usage};
pub use proposal::Proposal;
pub use provider::{Provider, Seen};
