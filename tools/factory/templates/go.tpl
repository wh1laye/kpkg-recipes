
build() {
  go build -trimpath -o {{NAME}} .
}

install() {
  install -Dm755 {{NAME}} "$DESTDIR/usr/bin/{{NAME}}"
}
