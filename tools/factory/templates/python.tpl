
build() {
  :
}

install() {
  python -m pip install --no-deps --no-build-isolation --root="$DESTDIR" --prefix=/usr .
}
