"""Settings adapter for updates. YEMI-Shell: no updater of its own yet; the original one would install the
desktop these files came from over this shell, so nothing here runs anything."""


def status():
    return dict(provider='yemi-shell', supported=False, error='YEMI SHELL has no updater yet.', phase='unavailable', pending={})


def check(cached=None):
    return status()


def start(action):
    raise RuntimeError('YEMI SHELL has no updater yet.')


def configure(enabled):
    raise RuntimeError('YEMI SHELL has no updater yet.')
