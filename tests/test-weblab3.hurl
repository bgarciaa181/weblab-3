# apolo: http redirects to https
GET http://192.168.57.11/
Host: apolo.olimpo.test
HTTP 302
[Asserts]
header "Location" == "https://apolo.olimpo.test/"

# apolo: https works
GET https://192.168.57.11/
Host: apolo.olimpo.test
[Options]
insecure: true
HTTP 200

# atenea: http redirects to https
GET http://192.168.57.11/
Host: atenea.olimpo.test
HTTP 302
[Asserts]
header "Location" == "https://atenea.olimpo.test/"

# atenea: https works
GET https://192.168.57.11/
Host: atenea.olimpo.test
[Options]
insecure: true
HTTP 200
