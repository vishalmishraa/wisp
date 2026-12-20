// NSURL in the Mac bridge checks the final native URL before use.
// Only the ID and an optional start time survive the YouTube parser.
#[derive(Debug, PartialEq)]
pub enum Source<'a> {
    File(&'a str),
    Stream(&'a str),
    Youtube { id: &'a str, start: u32 },
}

fn parameter<'a>(query: &'a str, name: &str) -> Option<&'a str> {
    query
        .split('&')
        .filter_map(|pair| pair.split_once('='))
        .find_map(|(key, value)| (key == name).then_some(value))
}

fn timestamp(s: &str) -> Option<u32> {
    let (mut total, mut n) = (0u32, 0u32);
    for c in s.chars() {
        let factor = match c {
            '0'..='9' => {
                n = n.checked_mul(10)?.checked_add(c as u32 - '0' as u32)?;
                continue;
            }
            'h' => 3600,
            'm' => 60,
            's' => 1,
            _ => return None,
        };
        total = total.checked_add(n.checked_mul(factor)?)?;
        n = 0;
    }
    total.checked_add(n)
}

pub fn link(raw: &str) -> Result<Source<'_>, &'static str> {
    let url = raw.trim();
    const INVALID: &str = "Enter a complete HTTPS video or YouTube link.";
    if url.len() > 16384 || url.contains(|c: char| c.is_whitespace() || c.is_control() || c == '\\')
    {
        return Err(INVALID);
    }
    let (scheme, rest) = url.split_once("://").ok_or(INVALID)?;
    if !scheme.eq_ignore_ascii_case("https") {
        return Err("Use an HTTPS link for secure playback.");
    }
    let end = rest.find(['/', '?', '#']).unwrap_or(rest.len());
    let authority = &rest[..end];
    if authority.is_empty() || authority.contains(['@', '%']) {
        return Err(INVALID);
    }
    let host = authority.strip_suffix(":443").unwrap_or(authority);
    let short = host.eq_ignore_ascii_case("youtu.be");
    let youtube = [
        "youtube.com",
        "www.youtube.com",
        "m.youtube.com",
        "music.youtube.com",
        "youtube-nocookie.com",
        "www.youtube-nocookie.com",
    ];
    if !short && !youtube.iter().any(|name| host.eq_ignore_ascii_case(name)) {
        return Ok(Source::Stream(url));
    }
    let tail = &rest[end..];
    let (tail, fragment) = tail.split_once('#').unwrap_or((tail, ""));
    let (path, query) = tail.split_once('?').unwrap_or((tail, ""));
    let path = path.trim_matches('/');
    let id = if short {
        Some(path)
    } else if path == "watch" {
        parameter(query, "v")
    } else {
        path.split_once('/')
            .and_then(|(kind, id)| matches!(kind, "shorts" | "live" | "embed").then_some(id))
    };
    let id = id
        .filter(|s| {
            s.len() == 11
                && s.bytes()
                    .all(|b| b.is_ascii_alphanumeric() || b == b'_' || b == b'-')
        })
        .ok_or("Paste a link to one YouTube video, Short, or live stream.")?;
    let start = parameter(query, "t")
        .or_else(|| parameter(query, "start"))
        .or_else(|| parameter(fragment, "t"))
        .and_then(timestamp)
        .unwrap_or_default();
    Ok(Source::Youtube { id, start })
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn direct_links_keep_signatures() {
        for s in [
            "https://cdn.test/a.m3u8?sig=aaa%2Fbbb&ts=1",
            "https://youtube.com.other.test/movie.mp4",
        ] {
            assert_eq!(link(s), Ok(Source::Stream(s)));
        }
    }
    #[test]
    fn embeds_only_canonical_videos() {
        for s in [
            "https://youtu.be/1234_-abcde?t=1m30s",
            "https://www.youtube.com/watch?x=1&v=1234_-abcde#t=90",
            "https://m.youtube.com/shorts/1234_-abcde?start=90",
            "https://youtube.com/live/1234_-abcde?t=90s",
        ] {
            assert_eq!(
                link(s),
                Ok(Source::Youtube {
                    id: "1234_-abcde",
                    start: 90
                })
            );
        }
    }
    #[test]
    fn rejects_unsafe_or_invalid_links() {
        for s in [
            "file:///tmp/x",
            "javascript:alert(1)",
            "http://test/movie",
            "https://",
            "https://user@host",
            "https://host\\evil",
            "https://host/\na",
            "https://youtube.com/watch?v=bad",
            "https://youtu.be/12345678901/more",
            "https://youtube.com/playlist?list=x",
        ] {
            assert!(link(s).is_err(), "{s}");
        }
        assert_eq!(timestamp("9999999999999m"), None);
    }
}
