# Weblab 2: authentication and authorization in Apache

This lab continues [weblab-1](https://github.com/bgarciaa181/weblab-1). I use the same two virtual machines:

- `dns`: the DNS server, `ns1.olimpo.test` (192.168.57.10)
- `web`: the web server, `mercurio.olimpo.test` (192.168.57.11), with the site `apolo.olimpo.test`

The host IP in the lab network is 192.168.57.1.

## How to run it

```
vagrant up
hurl --test tests/test-weblab2.hurl
```

## Files

- `Vagrantfile`: the Vagrant project with the two machines.
- `apache2-provision.sh`: configures Apache and creates the user for `/privado`.
- `dns-provision.sh`: configures the DNS server and installs `curl`.
- `files/`: configuration files and the web pages (`privado`, `solo-ip`, `solo-dominio`).
- `tests/test-weblab2.hurl`: the Hurl tests.
- `img/`: the screenshots of this README.

## 1. Basic authentication with .htaccess

The directory `/privado` of `apolo.olimpo.test` asks for a user and a password.

First I added a `<Directory>` block in the site configuration, so `.htaccess` can configure the authentication:

```
<Directory /var/www/apolo.olimpo.test/privado>
    AllowOverride AuthConfig
    Require all granted
</Directory>
```

Then I checked the syntax and reloaded Apache.

![Configtest and reload](img/privado-configtest.png)

I created the password file outside the public directory, with the user `alumno`. The file belongs to `root:www-data` and has permission 640.

![Creating the user alumno](img/privado-htpasswd.png)

The `.htaccess` file inside `privado`:

![The .htaccess file](img/privado-htaccess.png)

Now I check the access. Without credentials the server answers `401 Unauthorized`:

![Request without credentials](img/privado-401.png)

With the right user and password it answers `200 OK` and shows the page:

![Request with the right password](img/privado-200.png)

With a wrong password it answers `401` again:

![Request with a wrong password](img/privado-mala-contrasena.png)

## 2. Restrict a page by IP

The page `solo-ip` must be blocked for the host (192.168.57.1), but it must work for the rest of IPs, like the DNS server (192.168.57.10). The restriction is only for this directory, not for the whole site.

I created the page:

![Creating the page solo-ip](img/solo-ip-pagina.png)

In the site configuration I used `<RequireAll>` with `Require not ip`. The block of `solo-ip` is the first one in this screenshot:

![Configuration of solo-ip and solo-dominio](img/solo-config.png)

Then I checked the syntax and reloaded Apache:

![Configtest and reload](img/solo-ip-configtest.png)

From the host the answer is `403 Forbidden`. I use the `Host` header so Apache chooses the right virtual host:

![Request from the host](img/solo-ip-403.png)

From the DNS server the answer is `200 OK`:

![Request from the DNS server](img/solo-ip-200.png)

## 3. Restrict a page by domain

The page `solo-dominio` must be blocked for computers of the domain `olimpo.test`, like the DNS server. Apache needs the reverse DNS to know the domain of the client, so first I checked it from the web server.

The IP of the DNS server resolves to `ns1.olimpo.test`:

![Reverse resolution](img/solo-dominio-reverse.png)

And that name resolves back to 192.168.57.10:

![Direct resolution](img/solo-dominio-directa.png)

In the configuration I used `<RequireAll>` with `Require not host olimpo.test` (the second block of the screenshot above). I checked the syntax and reloaded Apache:

![Configtest and reload](img/solo-dominio-configtest.png)

From the DNS server (it is in `olimpo.test`) the answer is `403 Forbidden`:

![Request from the DNS server](img/solo-dominio-403.png)

From the host (it is not in `olimpo.test`) the answer is `200 OK`:

![Request from the host](img/solo-dominio-200.png)

## 4. Automation with scripts

I did not need Ansible. The Vagrant provision scripts do all the work:

- The site configuration and the pages are in `files/`. The pages are in a synced folder, and `apache2-provision.sh` copies the Apache configuration.
- `apache2-provision.sh` also creates the user `alumno` and sets the owner and the permissions of the password file. For this I use `htpasswd -cbB`, so it does not ask for the password.
- `dns-provision.sh` installs `curl` on the DNS server.

The password of the lab user is only for this lab.

In the output of `vagrant up` we can see that the user is created and Apache starts:

![Output of vagrant up](img/script-provision.png)

## 5. Tests with Hurl

The file `tests/test-weblab2.hurl` has five tests, and all of them run from the host:

1. `/privado/` without credentials gives `401`.
2. `/privado/` with the right user and password gives `200`.
3. `/privado/` with a wrong password gives `401`.
4. `/solo-ip/` gives `403`.
5. `/solo-dominio/` gives `200`.

I ran them after a clean `vagrant up` and they all passed:

![Hurl tests](img/hurl-tests.png)
