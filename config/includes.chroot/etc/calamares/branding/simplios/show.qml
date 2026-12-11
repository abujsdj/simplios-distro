import QtQuick 2.0
import calamares.slideshow 1.0

Presentation {
    id: presentation

    Timer {
        interval: 8000
        running: true
        repeat: true
        onTriggered: presentation.goToNextSlide()
    }

    Slide {
        anchors.fill: parent
        Rectangle {
            anchors.fill: parent
            color: "#f8fafc"
            Column {
                anchors.centerIn: parent
                spacing: 14
                width: parent.width * 0.82
                Text {
                    text: "Добро пожаловать в SimpliOS"
                    font.pixelSize: 28
                    font.bold: true
                    color: "#0f172a"
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                Text {
                    text: "Привычный интерфейс в стиле Windows 10/11: кнопка «Пуск», панель задач, двойной клик мышкой и знакомые сочетания клавиш."
                    font.pixelSize: 16
                    color: "#334155"
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    width: parent.width
                }
            }
        }
    }

    Slide {
        anchors.fill: parent
        Rectangle {
            anchors.fill: parent
            color: "#f8fafc"
            Column {
                anchors.centerIn: parent
                spacing: 14
                width: parent.width * 0.82
                Text {
                    text: "Всё нужное уже установлено"
                    font.pixelSize: 28
                    font.bold: true
                    color: "#0f172a"
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                Text {
                    text: "Google Chrome, офисный пакет OnlyOffice (как Microsoft Office), плеер VLC, архиватор, скриншоты и магазин приложений Flathub готовы к работе сразу после установки."
                    font.pixelSize: 16
                    color: "#334155"
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    width: parent.width
                }
            }
        }
    }

    Slide {
        anchors.fill: parent
        Rectangle {
            anchors.fill: parent
            color: "#f8fafc"
            Column {
                anchors.centerIn: parent
                spacing: 14
                width: parent.width * 0.82
                Text {
                    text: "Поддержка программ Windows и никаких вирусов"
                    font.pixelSize: 28
                    font.bold: true
                    color: "#0f172a"
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                Text {
                    text: "Файлы .exe открываются двойным кликом через Wine или Bottles. Система основана на стабильном Debian и обновляется сама в фоновом режиме."
                    font.pixelSize: 16
                    color: "#334155"
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    width: parent.width
                }
            }
        }
    }
}
