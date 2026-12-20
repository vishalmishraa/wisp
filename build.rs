use std::{env, path::PathBuf, process::Command};

fn main() {
    let out = PathBuf::from(env::var_os("OUT_DIR").unwrap());
    let mut compiler = Command::new("xcrun");
    compiler
        .args([
            "clang",
            "-fobjc-arc",
            "-fmodules",
            "-Os",
            "-Wall",
            "-Wextra",
            "-Werror",
            "-Wno-unused-parameter",
            "-mmacosx-version-min=13.0",
            "-c",
            "macos/App.m",
            "-o",
        ])
        .arg(out.join("App.o"));
    compiler.arg(format!("-fmodules-cache-path={}/modules", out.display()));
    assert!(compiler.status().unwrap().success());
    println!("cargo:rerun-if-changed=macos");
    println!("cargo:rustc-link-arg={}/App.o", out.display());
    println!("cargo:rustc-link-arg=-Wl,-dead_strip");
    for framework in [
        "Cocoa",
        "Carbon",
        "AVFoundation",
        "AVKit",
        "WebKit",
        "CoreMedia",
        "QuartzCore",
        "UniformTypeIdentifiers",
    ] {
        println!("cargo:rustc-link-lib=framework={framework}");
    }
    println!("cargo:rustc-link-lib=objc");
    println!("cargo:rustc-link-lib=System");
}
