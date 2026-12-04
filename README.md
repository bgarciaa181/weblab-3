# Weblab 3: secure web access (HTTPS in Apache)

This lab continues [weblab-2](https://github.com/bgarciaa181/weblab-2). I use the same two virtual machines:

- `dns`: the DNS server, `ns1.olimpo.test` (192.168.57.10)
- `web`: the web server, `mercurio.olimpo.test` (192.168.57.11), with the sites `apolo.olimpo.test` and `atenea.olimpo.test`

In this lab both sites use HTTPS with a self-signed certificate, and HTTP is redirected to HTTPS.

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

## 1. Firewall

I installed `ufw` and allowed the ports for SSH, HTTP and HTTPS, then I enabled it.

The lab says to use the profile "Apache Full", but it does not exist in Debian. So I used `ufw allow http` and `ufw allow https`.

![ufw status](img/ufw-status.png)

## 2. The self-signed certificate

First I ran `openssl` and typed the data by hand. The Common Name is `*.olimpo.test`, so the certificate is valid for the two sites.

![Data of the certificate](img/openssl-req-datos.png)

After that I used the second way of the lab: a configuration file, `olimpo.cnf`. It has the data and also the Subject Alternative Name (SAN), which modern browsers need.

![The file olimpo.cnf](img/olimpo-cnf.png)

I created the key and the certificate with this file. I used `sudo` because the files go to `/etc/ssl`.

![Creating the key and the certificate](img/openssl-config.png)

Then I checked that the SAN is in the certificate:

![SAN of the certificate](img/san-verificacion.png)

Finally I set the owner and the permissions. The private key is `root:ssl-cert` with permission 640, and the certificate is `root:root` with permission 644.

![Owner and permissions](img/permisos-clave-certificado.png)

## 3. Apache with SSL: apolo

I used the file `apolo.olimpo.test.ssl.conf` of the lab. It has the virtual host on port 443, the certificate and the key, and `SSLRequireSSL` in the directory.

![apolo.olimpo.test.ssl.conf](img/apolo-ssl-conf.png)

I enabled the module `ssl` and the site, and then I checked the syntax and reloaded Apache.

![Configtest and reload](img/apolo-configtest-reload.png)

When I open `https://apolo.olimpo.test` the browser shows a warning. This is normal with a self-signed certificate, because no certificate authority signed it.

![Warning in the browser](img/https-apolo-aviso.png)

In the advanced options I can continue to the site:

![Advanced options](img/https-apolo-avanzado.png)

And the page opens by HTTPS:

![apolo by HTTPS](img/https-apolo-pagina.png)

## 4. Redirect from HTTP to HTTPS

In the old file `apolo.olimpo.test.conf` I added this line in the virtual host of port 80:

```
Redirect / https://apolo.olimpo.test/
```

I checked it, reloaded Apache and looked for the line in the file:

![Redirect in the configuration](img/apolo-redirect-conf.png)

If I type `http://apolo.olimpo.test` in the browser...

![Address with http](img/redireccion-apolo-http.png)

...it goes to `https://apolo.olimpo.test` alone:

![Redirected to https](img/redireccion-apolo.png)

## 5. atenea.olimpo.test

I did the same for `atenea.olimpo.test`. The lab does not give the file, so I copied the one of apolo and changed the name and the `DocumentRoot`.

![atenea.olimpo.test.ssl.conf](img/atenea-ssl-conf.png)

I copied the file and enabled the site:

![Enabling atenea](img/atenea-a2ensite.png)

I added the line `Redirect / https://atenea.olimpo.test/` to `atenea.olimpo.test.conf`, and I checked and reloaded Apache:

![Redirect of atenea](img/atenea-redirect-conf.png)

In the browser it works like apolo. First the warning:

![Warning of atenea](img/https-atenea-aviso.png)

Then the page by HTTPS:

![atenea by HTTPS](img/https-atenea-pagina.png)

And the redirect, from `http://` to `https://`:

![Address with http](img/redireccion-atenea-http.png)

![Redirected to https](img/redireccion-atenea.png)

## 6. Automation with scripts

I did not use Ansible. The script `apache2-provision.sh` does all the work when I run `vagrant up`:

- It copies the Apache configuration and enables the sites of the previous lab.
- It installs `ufw`, allows SSH, HTTP and HTTPS, and enables the firewall. I use `ufw --force enable` so it does not ask a question.
- It enables the module `ssl` and creates the key and the certificate with `olimpo.cnf`. In the script I use the full path of the file, `/vagrant/files/mercurio.olimpo.test/olimpo.cnf`.
- It sets the owner and the permissions of the key and the certificate.
- It copies the two `.ssl.conf` files and enables the two SSL sites.
- At the end it restarts Apache.

I tested it with a clean `vagrant up`, and at the end Apache was `active (running)`.

## 7. Tests with Hurl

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
- The lab says `-days 365` in one place and `-days 825` in the command with `olimpo.cnf`. I used 825, like in that command.
- To open the sites in the browser of my Windows laptop I added a line to the `hosts` file: `192.168.57.11 apolo.olimpo.test atenea.olimpo.test`, because my laptop does not use the lab DNS server.
- I cloned the repository on Windows, and Git changed the line endings of the files. Linux did not read them well, so I added a `.gitattributes` file to keep the Linux line endings.
