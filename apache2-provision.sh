#
# Copiar ficheros de configuración de apache2 que incluyen:
#
# - apache2.conf,
# - apolo.olimpo.test.conf
# - atenea.olimpo.test.conf
#

cp -v /vagrant/files/mercurio.olimpo.test/apache2.conf /etc/apache2/
cp -v /vagrant/files/mercurio.olimpo.test/apolo.olimpo.test.conf /etc/apache2/sites-available/
cp -v /vagrant/files/mercurio.olimpo.test/atenea.olimpo.test.conf /etc/apache2/sites-available/

#
# Habilitar los servidores virtuales
#

a2ensite apolo.olimpo.test.conf
a2ensite atenea.olimpo.test.conf

#
# Crear el usuario para la autenticación básica de /privado
# (el fichero de contraseñas queda fuera del DocumentRoot)
#

htpasswd -cbB /etc/apache2/.htpasswd-apolo alumno usuario
chown root:www-data /etc/apache2/.htpasswd-apolo
chmod 640 /etc/apache2/.htpasswd-apolo

#
# Reiniciar el servicio
#

systemctl restart apache2
systemctl status apache2