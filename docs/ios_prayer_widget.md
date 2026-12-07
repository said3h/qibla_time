# Widget «Próxima oración» (iOS)

- Desde iOS 16: tamaños pequeño y mediano en Inicio; en línea y rectangular en Bloqueo.
- Runner publica los horarios de hoy y los seis días siguientes en el App Group
  `group.com.qiblatime.shared`. WidgetKit recibe entradas para los cambios de oración,
  sin cuenta, red ni un servicio en segundo plano. Si faltan horarios o se agotan,
  el widget pide abrir Qibla Time. Al viajar, abrir la app para que use la ubicación actual.
- El widget de Android conserva su formato y su integración actuales.

## Antes de distribuir

Xcode debe poder firmar Runner y la extensión `com.qiblatime.mobile.QiblaTimeWidget`
con el mismo equipo y el App Group habilitado en ambos perfiles. La extensión hereda
la versión y el número de compilación de Flutter.

Con una compilación instalada, abre Qibla Time, deja que cargue los horarios y añade
el widget en Inicio y Bloqueo. Comprueba los cuatro tamaños, que la hora coincida con
la app y que después de Isha muestre el Fajr del día siguiente. Cambia la ciudad o el
método de cálculo y vuelve a comprobarlo con la app abierta y luego en modo avión.

En Xcode 27.2 en el Mac mini, el ajuste heredado de iOS 14 impide la compilación
normal. Para comprobar solo la integración y el empaquetado sin cambiar el mínimo
del proyecto, con Flutter y CocoaPods ya preparados:

```sh
xcodebuild -workspace ios/Runner.xcworkspace -scheme Runner \
  -configuration Debug -destination 'generic/platform=iOS' \
  IPHONEOS_DEPLOYMENT_TARGET=16.0 CODE_SIGNING_ALLOWED=NO
```
