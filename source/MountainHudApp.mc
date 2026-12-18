using Toybox.Application;
using Toybox.WatchUi;

class MountainHudApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        var view = new MountainHudView();
        return [view, new MountainHudDelegate(view)];
    }
}

class MountainHudDelegate extends WatchUi.BehaviorDelegate {
    var _view;
    function initialize(view) {
        BehaviorDelegate.initialize();
        _view = view;
    }
    function onSelect() {
        _view.togglePage();
        return true;
    }
    function onNextPage() {
        _view.nextDataPage();
        return true;
    }
    function onPreviousPage() {
        _view.previousDataPage();
        return true;
    }
    function onTap(event) {
        var xy = event.getCoordinates();
        _view.tap(xy[0], xy[1]);
        return true;
    }
    function onBack() {
        if (_view.isMusicPage()) {
            _view.togglePage();
            return true;
        }
        return false;
    }
}
