# language: es
Característica: CU-02 Login y recuperación de contraseña
  Como usuario registrado en ComuniSafe
  Quiero iniciar sesión con mis credenciales y poder recuperar mi contraseña si la olvido
  Para acceder de manera continua y segura a mi perfil y reportes

  Escenario: Inicio de sesión exitoso con cuenta verificada y acceso al perfil
    Dado que existe un usuario verificado con correo "juan.perez@comunisafe.cl", nombre "Juan Pérez" y contraseña "MiClaveSegura1"
    Cuando inicio sesión con correo "juan.perez@comunisafe.cl" y contraseña "MiClaveSegura1"
    Entonces la respuesta tiene código de estado 200
    Y la respuesta incluye un token de acceso de tipo "bearer"
    Cuando consulto el perfil del usuario autenticado con el token obtenido
    Entonces la respuesta tiene código de estado 200
    Y el perfil retornado corresponde al correo "juan.perez@comunisafe.cl" y nombre "Juan Pérez"

  Escenario: Error al iniciar sesión con cuenta no verificada
    Dado que existe un usuario registrado no verificado con correo "sin.verificar@comunisafe.cl", nombre "Sofía Vega" y contraseña "Password123!"
    Cuando inicio sesión con correo "sin.verificar@comunisafe.cl" y contraseña "Password123!"
    Entonces la respuesta tiene código de estado 403
    Y el detalle de error contiene "no está verificado"

  Escenario: Error al iniciar sesión con contraseña incorrecta o usuario inexistente
    Dado que existe un usuario verificado con correo "valido@comunisafe.cl", nombre "Mario Ruiz" y contraseña "ClaveCorrecta1"
    Cuando inicio sesión con correo "valido@comunisafe.cl" y contraseña "ClaveIncorrecta"
    Entonces la respuesta tiene código de estado 401
    Y el detalle de error es "Correo o contraseña incorrectos"
    Cuando inicio sesión con correo "fantasma@comunisafe.cl" y contraseña "Cualquiera123"
    Entonces la respuesta tiene código de estado 401
    Y el detalle de error es "Correo o contraseña incorrectos"

  Escenario: Recuperación y restablecimiento exitoso de contraseña
    Dado que existe un usuario verificado con correo "olvido@comunisafe.cl", nombre "Elena Mora" y contraseña "ClaveAntigua1!"
    Cuando solicito recuperación de contraseña para el correo "olvido@comunisafe.cl"
    Entonces la respuesta tiene código de estado 200
    Y el mensaje de respuesta contiene "código de recuperación"
    Y la cuenta "olvido@comunisafe.cl" tiene un token de recuperación generado en base de datos
    Cuando restablezco la contraseña de "olvido@comunisafe.cl" usando su token almacenado y la nueva contraseña "NuevaClave2026!"
    Entonces la respuesta tiene código de estado 200
    Y el mensaje de respuesta es "Contraseña restablecida con éxito"
    Cuando inicio sesión con correo "olvido@comunisafe.cl" y contraseña "ClaveAntigua1!"
    Entonces la respuesta tiene código de estado 401
    Cuando inicio sesión con correo "olvido@comunisafe.cl" y contraseña "NuevaClave2026!"
    Entonces la respuesta tiene código de estado 200
    Y la respuesta incluye un token de acceso de tipo "bearer"

  Escenario: Error al restablecer contraseña con código incorrecto
    Dado que existe un usuario verificado con correo "reset.malo@comunisafe.cl", nombre "Diego Pino" y contraseña "ClaveOriginal1!"
    Cuando solicito recuperación de contraseña para el correo "reset.malo@comunisafe.cl"
    Entonces la respuesta tiene código de estado 200
    Cuando restablezco la contraseña de "reset.malo@comunisafe.cl" con el código "999999" y la nueva contraseña "IntentoFallido1!"
    Entonces la respuesta tiene código de estado 400
    Y el detalle de error es "Código de recuperación incorrecto o vencido"

  Escenario: Error al restablecer contraseña de un usuario inexistente
    Cuando restablezco la contraseña de "desconocido@comunisafe.cl" con el código "123456" y la nueva contraseña "NuevaClave123!"
    Entonces la respuesta tiene código de estado 404
    Y el detalle de error es "Usuario no encontrado"
