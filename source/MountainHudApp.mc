using Toybox.Application;
using Toybox.WatchUi;

class MountainHudApp extends Application.AppBase {
    var _view;

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        _view = new MountainHudView();
        return [_view, new MountainHudDelegate(_view)];
    }

    function onStop(state) {
        if (_view != null) { _view.closeSession(); }
    }
}

class MountainHudDelegate extends WatchUi.BehaviorDelegate {
    var _view;
    function initialize(view) {
        BehaviorDelegate.initialize();
        _view = view;
    }
    function onSelect() {
        // Both target profiles map a face tap to Select. Let onTap get its coordinates.
        return false;
    }
    function onMenu() { return _view.menuTrip(); }
    function onHold(event) { return _view.holdTrip(); }
    function onRelease(event) { return _view.releaseTrip(); }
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
        if (_view.cancelReset()) { return true; }
        if (_view.isMusicPage()) {
            _view.togglePage();
            return true;
        }
        return false;
    }
}
