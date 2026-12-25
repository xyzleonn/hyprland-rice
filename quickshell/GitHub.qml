pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Contributions of the last year, read with the GitHub CLI and its login.
// Asks when the dashboard opens, at most every 10 minutes.
Singleton {
    id: root
    property string login: ""
    property int total: 0
    // [{ contributionDays: [{ date, weekday, contributionCount, contributionLevel }] }], oldest first
    property var weeks: []
    property bool failed: false
    property real loadedAt: 0

    function refresh(force) { if (!query.running && (force || Date.now() - loadedAt > 600000)) query.running = true; }

    Process {
        id: query
        command: ["gh", "api", "graphql", "-f", "query={viewer{login contributionsCollection{contributionCalendar{totalContributions weeks{contributionDays{date weekday contributionCount contributionLevel}}}}}}"]
        stdout: StdioCollector { id: out }
        onRunningChanged: if (running) root.failed = false
        onExited: code => {
            try {
                const v = JSON.parse(out.text).data.viewer, c = v.contributionsCollection.contributionCalendar;
                root.login = v.login;
                root.total = c.totalContributions;
                root.weeks = c.weeks;
                root.loadedAt = Date.now();
            } catch (e) { root.failed = true; }
        }
    }
}
