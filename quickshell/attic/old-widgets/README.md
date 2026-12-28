# The old widgets panel (imported, Mac style)

Taken off on 2026-12-28: "remove the quick touch widgets panel, remove everything". Nothing here is loaded; every file keeps its
path under `quickshell/`. It held the gallery, the widget editor, the widgets on the desktop and in the notification panel, and
Settings → Widgets. The widgets' own drawings were never brought in (only the weather art, which the island uses and which
stays in `qi/ui/widgets/types`), so the panel showed empty cards.

Still there: the desktop icons and the right-click menu (`qi/ui/desktop`, `WidgetContextMenu.qml`), and the owner's own widget strip on
the island (`qi/yemi/notchwidgets`). The two saved widget lists stay in `~/.config/yemi-shell/core/widgets.json`, unread.
The complete version is commit `32d37bf`.
