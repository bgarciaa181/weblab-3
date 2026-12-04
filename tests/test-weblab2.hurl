# Tests de la weblab-2 (se ejecutan desde el host)
# Uso: hurl --test tests/test-weblab2.hurl

# privado sin credenciales -> 401
GET http://192.168.57.11/privado/
Host: apolo.olimpo.test
HTTP 401

# privado con usuario y contraseña correctos -> 200
GET http://192.168.57.11/privado/
Host: apolo.olimpo.test
[BasicAuth]
alumno: usuario
HTTP 200
[Asserts]
body contains "Contenido privado de Apolo"

# privado con contraseña incorrecta -> 401
GET http://192.168.57.11/privado/
Host: apolo.olimpo.test
[BasicAuth]
alumno: incorrecta
HTTP 401

# solo-ip desde el host (192.168.57.1) -> 403
GET http://192.168.57.11/solo-ip/
Host: apolo.olimpo.test
HTTP 403

# solo-dominio desde el host (no es de olimpo.test) -> 200
GET http://192.168.57.11/solo-dominio/
Host: apolo.olimpo.test
HTTP 200
[Asserts]
body contains "Acceso permitido"
