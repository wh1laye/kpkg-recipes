
build() {
  cargo build --release --locked
}

install() {
  install -Dm755 target/release/{{NAME}} "$DESTDIR/usr/bin/{{NAME}}"
}
