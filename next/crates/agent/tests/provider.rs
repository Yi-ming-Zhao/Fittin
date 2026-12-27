//! What the lifter types about their service.

use fittin_agent::Seen;
use fittin_agent::provider::{MOST_CONTEXT, Provider, USUAL_CONTEXT, Wrong};

fn url(typed: &str) -> Result<String, Wrong> {
    match Provider::read(typed, "m", USUAL_CONTEXT) {
        Ok(provider) => Ok(provider.base_url),
        Err(wrong) => {
            assert_eq!(wrong.len(), 1, "{wrong:?}");
            Err(wrong[0])
        }
    }
}

#[test]
fn an_address_is_tidied() {
    for typed in [
        "https://example.com/v1",
        " https://example.com/v1/ ",
        "HTTPS://Example.COM/v1//",
        "https://example.com/v1/chat/completions",
        "https://example.com/v1/chat/completions/",
    ] {
        assert_eq!(url(typed).as_deref(), Ok("https://example.com/v1"), "{typed}");
    }
    assert_eq!(url("https://example.com").as_deref(), Ok("https://example.com"));
    assert_eq!(url("https://example.com/chat/completions").as_deref(), Ok("https://example.com"));
    // The path is not a host: its letters keep their case.
    assert_eq!(url("https://example.com:8443/Api").as_deref(), Ok("https://example.com:8443/Api"));
    assert_eq!(
        url("https://example.com/v1/?api-version=2").as_deref(),
        Ok("https://example.com/v1?api-version=2")
    );
    assert_eq!(url("https://example.com/v1?").as_deref(), Ok("https://example.com/v1"));
}

#[test]
fn a_request_goes_to_chat_completions() {
    let to = |typed| Provider::read(typed, "m", USUAL_CONTEXT).unwrap().endpoint();
    assert_eq!(to("https://example.com/v1"), "https://example.com/v1/chat/completions");
    assert_eq!(
        to("https://example.com/v1?api-version=2"),
        "https://example.com/v1/chat/completions?api-version=2"
    );
}

#[test]
fn an_address_without_a_lock_is_only_for_a_server_at_home() {
    for typed in [
        "http://localhost:11434/v1",
        "http://my.localhost/v1",
        "http://127.0.0.1:8080/v1",
        "http://[::1]:8080/v1",
        "http://192.168.1.20:1234/v1",
        "http://10.0.0.2/v1",
        "http://172.20.0.2/v1",
        "http://desk.local:1234/v1",
        "http://desk.lan/v1",
    ] {
        assert_eq!(url(typed).as_deref(), Ok(typed));
    }
    for typed in [
        "http://example.com/v1",
        "http://8.8.8.8/v1",
        "http://172.32.0.2/v1",
        "http://localhost.example.com/v1",
        "http://notlocalhost/v1",
        "http://[2001:db8::1]/v1",
    ] {
        assert_eq!(url(typed), Err(Wrong::NotSecure), "{typed}");
    }
}

#[test]
fn what_is_no_address_is_refused() {
    assert_eq!(url("  "), Err(Wrong::NoAddress));
    for typed in [
        "example.com/v1",
        "ftp://example.com",
        "https://",
        "https:///v1",
        "https://.com",
        "https://me:secret@example.com/v1",
        "https://exam ple.com",
        "https://example.com/v 1",
        "https://example.com/v\u{7}1",
        "https://example.com/v1#part",
        "https://example.com\\v1",
        "https://example.com:0/v1",
        "https://example.com:port/v1",
        "https://example.com:70000/v1",
        "https://[::zz]/v1",
        "https://exa$mple.com",
    ] {
        assert_eq!(url(typed), Err(Wrong::Address), "{typed}");
    }
    let long = format!("https://example.com/{}", "a".repeat(1_980));
    assert_eq!(url(&long[..2_000]).map(|url| url.len()), Ok(2_000));
    assert_eq!(url(&format!("{long}aa")), Err(Wrong::Address));
}

#[test]
fn everything_that_is_wrong_is_said_at_once() {
    let wrong = |model: &str, context| Provider::read("", model, context).unwrap_err();
    assert_eq!(wrong(" ", 8_191), [Wrong::NoAddress, Wrong::NoModel, Wrong::Context]);
    assert_eq!(wrong("a\nb", MOST_CONTEXT + 1), [Wrong::NoAddress, Wrong::Model, Wrong::Context]);
    assert_eq!(wrong(&"m".repeat(201), 8_192), [Wrong::NoAddress, Wrong::Model]);
    let fine = Provider::read("https://example.com", &"m".repeat(200), MOST_CONTEXT).unwrap();
    assert_eq!((fine.model.len(), fine.context_tokens, fine.seen), (200, MOST_CONTEXT, None));
}

#[test]
fn the_host_is_named_and_tools_are_offered_until_a_test_says_no() {
    let mut provider =
        Provider::read("https://example.com:8443/v1?a=b", " big model ", USUAL_CONTEXT).unwrap();
    assert_eq!(provider.host(), "example.com:8443");
    assert_eq!(provider.model, "big model");
    assert!(provider.has_tools());
    let mut seen = Seen { at: 5, tools: false, streams: true, usage: false };
    provider.seen = Some(seen);
    assert!(!provider.has_tools());
    seen.tools = true;
    provider.seen = Some(seen);
    assert!(provider.has_tools());
    let bare = Provider::read("https://example.com?a=b", "m", USUAL_CONTEXT).unwrap();
    assert_eq!(bare.host(), "example.com");
}

#[test]
fn an_older_document_can_be_read() {
    let old = r#"{"base_url":"https://example.com/v1","model":"m","context_tokens":8192}"#;
    let read: Provider = serde_json::from_str(old).unwrap();
    assert_eq!(read, Provider::read("https://example.com/v1", "m", 8_192).unwrap());
}
