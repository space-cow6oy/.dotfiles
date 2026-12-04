# okular

## ui scaling 
**for mac** 
`QT_SCALE_FACTOR=1.5 /Applications/Okular.app/Contents/MacOS/okular`

**windows**
```
$env:QT_SCALE_FACTOR="1.5"
Start-Process "C:\путь\к\okular.exe"
```

**linux**
`QT_SCALE_FACTOR=1.5 okular`

**Чтобы каждый раз не запускать команду вручную, можно изменить ярлык Okular.**
- Найди файл:
/usr/share/applications/org.kde.okular.desktop
- Найди строку Exec и измени её на:
Exec=env QT_SCALE_FACTOR=1.5 okular %U
