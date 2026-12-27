//! The service the lifter connected.

use serde::{Deserialize, Serialize};

/// How much a model can read at once, in tokens.
pub const LEAST_CONTEXT: u32 = 8_192;
pub const MOST_CONTEXT: u32 = 262_144;
pub const USUAL_CONTEXT: u32 = 32_768;
const MAX_ADDRESS: usize = 2_000;
const MAX_MODEL: usize = 200;
const PATH: &str = "/chat/completions";

/// Without the key: that stays with the app, in the secure storage of the device.
#[derive(Serialize, Deserialize, Debug, Clone, PartialEq, Eq)]
pub struct Provider {
    /// Without a slash at its end: `https://example.com/v1`.
    pub base_url: String,
    pub model: String,
    pub context_tokens: u32,
    /// What the last test showed. `None` until the connection was tested as it is now.
    #[serde(default)]
    pub seen: Option<Seen>,
}

#[derive(Serialize, Deserialize, Debug, Clone, Copy, PartialEq, Eq)]
pub struct Seen {
    pub at: i64,
    /// It called the tool it was asked to call. Without tools it cannot read the log.
    pub tools: bool,
    /// The answer came in pieces.
    pub streams: bool,
    /// It said how many tokens were used.
    pub usage: bool,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Wrong {
    NoAddress,
    /// Not the address of a web service.
    Address,
    /// `http://` sends the key in the open. Only for a server at home.
    NotSecure,
    NoModel,
    Model,
    Context,
}

impl Provider {
    /// What the lifter typed, tidied, or everything that is wrong with it.
    pub fn read(base_url: &str, model: &str, context_tokens: u32) -> Result<Self, Vec<Wrong>> {
        let mut wrong = Vec::new();
        let base_url = address(base_url).unwrap_or_else(|problem| {
            wrong.push(problem);
            String::new()
        });
        let model = model.trim();
        if model.is_empty() {
            wrong.push(Wrong::NoModel);
        } else if model.len() > MAX_MODEL || model.chars().any(char::is_control) {
            wrong.push(Wrong::Model);
        }
        if !(LEAST_CONTEXT..=MOST_CONTEXT).contains(&context_tokens) {
            wrong.push(Wrong::Context);
        }
        if !wrong.is_empty() {
            return Err(wrong);
        }
        Ok(Self { base_url, model: model.to_string(), context_tokens, seen: None })
    }

    /// Where a request goes.
    pub fn endpoint(&self) -> String {
        match self.base_url.split_once('?') {
            Some((path, query)) => format!("{path}{PATH}?{query}"),
            None => format!("{}{PATH}", self.base_url),
        }
    }

    /// The host of the address, for "goes straight to …".
    pub fn host(&self) -> &str {
        let after = self.base_url.split_once("://").map_or("", |(_, rest)| rest);
        after.split(['/', '?']).next().unwrap_or_default()
    }

    /// Whether tools are offered: yes, until a test showed that the model has none.
    pub fn has_tools(&self) -> bool {
        self.seen.is_none_or(|seen| seen.tools)
    }
}

/// `https://example.com/v1/chat/completions/` is `https://example.com/v1`.
fn address(typed: &str) -> Result<String, Wrong> {
    let typed = typed.trim();
    if typed.is_empty() {
        return Err(Wrong::NoAddress);
    }
    let odd = |c: char| c.is_whitespace() || c.is_control() || c == '#' || c == '\\';
    if typed.len() > MAX_ADDRESS || typed.contains(odd) {
        return Err(Wrong::Address);
    }
    let (scheme, rest) = typed.split_once("://").ok_or(Wrong::Address)?;
    let scheme = scheme.to_ascii_lowercase();
    let (path, query) = match rest.split_once('?') {
        Some((path, query)) => (path, Some(query)),
        None => (rest, None),
    };
    let (place, path) = match path.split_once('/') {
        Some((place, path)) => (place, path),
        None => (path, ""),
    };
    let place = place.to_ascii_lowercase();
    // `user:password@host` would put a secret into a setting that is not a secret.
    let host = if place.contains('@') { None } else { host(&place) };
    let host = host.ok_or(Wrong::Address)?;
    match scheme.as_str() {
        "https" => {}
        "http" if at_home(host) => {}
        "http" => return Err(Wrong::NotSecure),
        _ => return Err(Wrong::Address),
    }
    let path = path.trim_end_matches('/');
    let path = path.strip_suffix(PATH.trim_start_matches('/')).unwrap_or(path);
    let path = path.trim_end_matches('/');
    let mut address = format!("{scheme}://{place}");
    if !path.is_empty() {
        address = format!("{address}/{path}");
    }
    if let Some(query) = query.filter(|query| !query.is_empty()) {
        address = format!("{address}?{query}");
    }
    Ok(address)
}

/// The host of `host:port`, when both can be one.
fn host(place: &str) -> Option<&str> {
    let (host, port) = match place.rsplit_once(':') {
        // The colons inside `[::1]` are not that of a port.
        Some((host, port)) if !port.contains(']') => (host, Some(port)),
        _ => (place, None),
    };
    if port.is_some_and(|port| port.parse::<u16>().map_or(true, |port| port == 0)) {
        return None;
    }
    let bare = host.strip_prefix('[').and_then(|host| host.strip_suffix(']'));
    let fits = match bare {
        Some(six) => six.parse::<std::net::Ipv6Addr>().is_ok(),
        None => {
            !host.is_empty()
                && !host.starts_with('.')
                && host.chars().all(|c| c.is_alphanumeric() || c == '-' || c == '.' || c == '_')
        }
    };
    fits.then_some(host)
}

/// A server on this device or in the same network.
fn at_home(host: &str) -> bool {
    if let Ok(four) = host.parse::<std::net::Ipv4Addr>() {
        return four.is_loopback() || four.is_private();
    }
    host == "[::1]"
        || host == "localhost"
        || [".localhost", ".local", ".lan"].iter().any(|end| host.ends_with(end))
}
