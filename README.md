# Weblab 3: secure web access (HTTPS in Apache)

This lab continues [weblab-2](https://github.com/bgarciaa181/weblab-2). I use the same two virtual machines:

- `dns`: the DNS server, `ns1.olimpo.test` (192.168.57.10)
- `web`: the web server, `mercurio.olimpo.test` (192.168.57.11), with the sites `apolo.olimpo.test` and `atenea.olimpo.test`

In this lab both sites use HTTPS with a self-signed certificate, and HTTP is redirected to HTTPS.

## Summary of the steps

1. Open the ports in the firewall (`ufw`).
2. Create a self-signed certificate and a private key with `openssl`.
3. Protect the key and the certificate with owner and permissions.
4. Configure Apache for SSL (a new `.ssl.conf` file for each site) and enable it.
5. Redirect HTTP to HTTPS in the old site files (port 80).
6. Do the same for `atenea.olimpo.test`.
7. Automate everything in `apache2-provision.sh`.
8. Test with Hurl.

## How to run it

```
vagrant up
hurl --test tests/test-weblab3.hurl
```

I need Hurl on the host to run the tests. On Windows I installed it with:

```
winget install Orange-OpenSource.Hurl
```

After the installation I had to open a new terminal, so the `hurl` command is found.

## Files

- `Vagrantfile`: the Vagrant project with the two machines.
- `apache2-provision.sh`: configures the firewall, the certificate and Apache.
- `dns-provision.sh`: configures the DNS server.
- `files/mercurio.olimpo.test/`: the Apache configuration files, including `olimpo.cnf` (for the certificate) and the two `.ssl.conf` files.
- `files/apolo.olimpo.test/` and `files/atenea.olimpo.test/`: the web pages.
- `tests/test-weblab3.hurl`: the Hurl tests of this lab.
- `tests/test-weblab2.hurl`: the tests of the previous lab. They give `302` now, because of the redirect to HTTPS.
- `img/`: the screenshots of this README.

All the commands of the steps 1 to 6 are run inside the web machine (`vagrant ssh web`).

## 1. Firewall

First I install a firewall, `ufw`, and I open the ports for SSH, HTTP and HTTPS.

```
sudo apt install ufw
sudo ufw allow ssh
sudo ufw allow http
sudo ufw allow https
sudo ufw enable
sudo ufw status
```

The lab says to use the profile "Apache Full", but it does not exist in Debian (the command gives an error). So I used `ufw allow http` and `ufw allow https`.

![ufw status](img/ufw-status.png)

## 2. The self-signed certificate

A certificate has a public key that we share with the visitors. The private key stays in the server. "Self-signed" means that we sign the certificate ourselves, and no certificate authority does it.

First I used `openssl` and typed the data by hand. The Common Name is `*.olimpo.test`, so the certificate is valid for all the sites of the domain.

```
sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
    -keyout /etc/ssl/private/olimpo.test.key \
    -out /etc/ssl/certs/olimpo.test.crt
```

- `req -x509`: creates a certificate.
- `-nodes`: no passphrase for the key, so Apache can start without asking for it.
- `-days 365`: the certificate is valid for one year.
- `-newkey rsa:2048`: creates a new key of 2048 bits.
- `-keyout` and `-out`: where the key and the certificate go.

![Data of the certificate](img/openssl-req-datos.png)

After that I used the second way of the lab: a configuration file, `olimpo.cnf`. It has all the data, so `openssl` does not ask questions. It also has the Subject Alternative Name (SAN), which modern browsers need to accept the certificate.

File `files/mercurio.olimpo.test/olimpo.cnf`:

```
[ req ]
default_bits       = 2048
default_keyfile    = /etc/ssl/private/olimpo.test.key
distinguished_name = req_distinguished_name
x509_extensions    = v3_req
prompt             = no

[ req_distinguished_name ]
countryName            = ES
stateOrProvinceName    = Andalucía
localityName           = Granada
organizationName       = Olimpo SA
organizationalUnitName = OlimpoDev
commonName             = *.olimpo.test
emailAddress           = webmaster@olimpo.test

[ v3_req ]
basicConstraints = CA:FALSE
keyUsage         = nonRepudiation, digitalSignature, keyEncipherment
subjectAltName   = @alt_names

[ alt_names ]
DNS.1 = *.olimpo.test
DNS.2 = olimpo.test
```

![The file olimpo.cnf](img/olimpo-cnf.png)

I created the key and the certificate with this file. I went to the folder of the file first. I use `sudo` because the files go to `/etc/ssl`.

```
cd /vagrant/files/mercurio.olimpo.test
sudo openssl req -x509 -nodes -days 825 -newkey rsa:2048 \
    -keyout /etc/ssl/private/olimpo.test.key \
    -out /etc/ssl/certs/olimpo.test.crt \
    -config olimpo.cnf
```

![Creating the key and the certificate](img/openssl-config.png)

Then I checked that the SAN is in the certificate:

```
openssl x509 -in /etc/ssl/certs/olimpo.test.crt -noout -text | grep -A 2 "Subject Alternative Name"
```

The output shows `DNS:*.olimpo.test, DNS:olimpo.test`.

![SAN of the certificate](img/san-verificacion.png)

## 3. Owner and permissions of the files

The lab asks me to protect the files with more restrictive permissions. I change the owner and the group of the key and the certificate, and the access permissions.

```
sudo chown root:ssl-cert /etc/ssl/private/olimpo.test.key
sudo chmod 640 /etc/ssl/private/olimpo.test.key
sudo chown root:root /etc/ssl/certs/olimpo.test.crt
sudo chmod 644 /etc/ssl/certs/olimpo.test.crt
```

![Owner and permissions](img/permisos-clave-certificado.png)

## 4. Apache with SSL: apolo

I wrote the file `apolo.olimpo.test.ssl.conf` of the lab. It has the virtual host on port 443, the certificate and the key (`SSLEngine on`, `SSLCertificateFile`, `SSLCertificateKeyFile`), and `SSLRequireSSL`, which activates SSL in the directory.

File `files/mercurio.olimpo.test/apolo.olimpo.test.ssl.conf`:

```
<IfModule mod_ssl.c>
  <VirtualHost _default_:443>
    ServerAdmin webmaster@olimpo.test
    ServerName apolo.olimpo.test
    DocumentRoot /var/www/apolo.olimpo.test
    ErrorLog ${APACHE_LOG_DIR}/apolo.olimpo.test.error.log
    CustomLog ${APACHE_LOG_DIR}/apolo.olimpo.test.access.log combined
    SSLEngine on
    SSLCertificateFile /etc/ssl/certs/olimpo.test.crt
    SSLCertificateKeyFile /etc/ssl/private/olimpo.test.key
    <Directory /var/www/apolo.olimpo.test>
      SSLRequireSSL
    </Directory>
  </VirtualHost>
</IfModule>
```

![apolo.olimpo.test.ssl.conf](img/apolo-ssl-conf.png)

Then I copied the file to Apache, enabled the module `ssl` and the site, checked the syntax and reloaded Apache:

```
sudo cp /vagrant/files/mercurio.olimpo.test/apolo.olimpo.test.ssl.conf /etc/apache2/sites-available/
sudo a2enmod ssl
sudo a2ensite apolo.olimpo.test.ssl.conf
sudo apache2ctl configtest
sudo systemctl reload apache2
```

`configtest` must say `Syntax OK`.

![Configtest and reload](img/apolo-configtest-reload.png)

When I open `https://apolo.olimpo.test` the browser shows a warning. This is normal with a self-signed certificate, because no certificate authority signed it.

![Warning in the browser](img/https-apolo-aviso.png)

In the advanced options I can continue to the site:

![Advanced options](img/https-apolo-avanzado.png)

And the page opens by HTTPS:

![apolo by HTTPS](img/https-apolo-pagina.png)

## 5. Redirect from HTTP to HTTPS

The site must also answer on port 80 and send the visitor to HTTPS. In the old file `apolo.olimpo.test.conf` I added this line in the virtual host of port 80, under `ServerName`:

```
Redirect / https://apolo.olimpo.test/
```

I copied the file, checked the syntax, reloaded Apache and looked for the line:

```
sudo cp /vagrant/files/mercurio.olimpo.test/apolo.olimpo.test.conf /etc/apache2/sites-available/
sudo apache2ctl configtest
sudo systemctl reload apache2
grep Redirect /etc/apache2/sites-available/apolo.olimpo.test.conf
```

![Redirect in the configuration](img/apolo-redirect-conf.png)

If I type `http://apolo.olimpo.test` in the browser...

![Address with http](img/redireccion-apolo-http.png)

...it goes to `https://apolo.olimpo.test` alone:

![Redirected to https](img/redireccion-apolo.png)

## 6. atenea.olimpo.test

I did the same for `atenea.olimpo.test`. The lab does not give the file, so I copied the one of apolo and changed the names and the `DocumentRoot`.

File `files/mercurio.olimpo.test/atenea.olimpo.test.ssl.conf`:

```
<IfModule mod_ssl.c>
  <VirtualHost _default_:443>
    ServerAdmin webmaster@olimpo.test
    ServerName atenea.olimpo.test
    DocumentRoot /var/www/atenea.olimpo.test
    ErrorLog ${APACHE_LOG_DIR}/atenea.olimpo.test.error.log
    CustomLog ${APACHE_LOG_DIR}/atenea.olimpo.test.access.log combined
    SSLEngine on
    SSLCertificateFile /etc/ssl/certs/olimpo.test.crt
    SSLCertificateKeyFile /etc/ssl/private/olimpo.test.key
    <Directory /var/www/atenea.olimpo.test>
      SSLRequireSSL
    </Directory>
  </VirtualHost>
</IfModule>
```

![atenea.olimpo.test.ssl.conf](img/atenea-ssl-conf.png)

I copied the file and enabled the site (the module `ssl` was already enabled):

```
sudo cp /vagrant/files/mercurio.olimpo.test/atenea.olimpo.test.ssl.conf /etc/apache2/sites-available/
sudo a2ensite atenea.olimpo.test.ssl.conf
```

![Enabling atenea](img/atenea-a2ensite.png)

Then I added this line to `atenea.olimpo.test.conf`, under `ServerName`, and I checked, reloaded and looked for the line, like in apolo:

```
Redirect / https://atenea.olimpo.test/
```

```
sudo cp /vagrant/files/mercurio.olimpo.test/atenea.olimpo.test.conf /etc/apache2/sites-available/
sudo apache2ctl configtest
sudo systemctl reload apache2
grep Redirect /etc/apache2/sites-available/atenea.olimpo.test.conf
```

![Redirect of atenea](img/atenea-redirect-conf.png)

In the browser it works like apolo. First the warning:

![Warning of atenea](img/https-atenea-aviso.png)

Then the page by HTTPS:

![atenea by HTTPS](img/https-atenea-pagina.png)

And the redirect, from `http://` to `https://`:

![Address with http](img/redireccion-atenea-http.png)

![Redirected to https](img/redireccion-atenea.png)

## 7. Automation with scripts

I did not use Ansible. The script `apache2-provision.sh` does all the work when I run `vagrant up`. It uses the same commands as before, without `sudo` (the provision runs as root):

- It copies the Apache configuration and enables the sites of the previous lab.
- It installs `ufw`, allows SSH, HTTP and HTTPS, and enables the firewall. I use `ufw --force enable` so it does not ask a question.
- It enables the module `ssl` and creates the key and the certificate with `olimpo.cnf`. In the script I use the full path of the file, `/vagrant/files/mercurio.olimpo.test/olimpo.cnf`, because the script does not run in that folder.
- It sets the owner and the permissions of the key and the certificate.
- It copies the two `.ssl.conf` files and enables the two SSL sites.
- At the end it restarts Apache.

The Redirect lines are already in the site files of the folder `files/`, so the script copies them with the rest.

I tested it with a clean `vagrant up`, and at the end Apache was `active (running)`.

## 8. Tests with Hurl

The file `tests/test-weblab3.hurl` has four tests, and all of them run from the host:

1. `http://` to apolo gives `302` and the header `Location` is `https://apolo.olimpo.test/`.
2. `https://` to apolo gives `200`.
3. `http://` to atenea gives `302` and the header `Location` is `https://atenea.olimpo.test/`.
4. `https://` to atenea gives `200`.

The certificate is self-signed, so the HTTPS tests use `insecure: true`. If not, Hurl does not accept the certificate. As in the previous lab, I use the IP and the `Host` header.

They all pass:

![Hurl tests](img/hurl-weblab3.png)

## Notes

- The lab uses two names for the key and the certificate (`olimpo.key` and `olimpo.test.key`). I used `olimpo.test.key` and `olimpo.test.crt` everywhere, like in the `olimpo.cnf` part.
- The lab says `-days 365` in one place and `-days 825` in the command with `olimpo.cnf`. I used each one where the lab says it.
- To open the sites in the browser of my Windows laptop I added a line to the `hosts` file: `192.168.57.11 apolo.olimpo.test atenea.olimpo.test`, because my laptop does not use the lab DNS server.
- I cloned the repository on Windows, and Git changed the line endings of the files. Linux did not read them well, so I added a `.gitattributes` file to keep the Linux line endings.
