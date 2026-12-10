# language: es
Característica: CU-01 Registro y verificación de cuenta
  Como ciudadano o administrador de ComuniSafe
  Quiero registrar una cuenta nueva y verificar mi correo electrónico
  Para poder autenticarme de forma segura en la plataforma

  Escenario: Registro exitoso de un ciudadano y verificación con código válido
    Dado que no existe una cuenta registrada con el correo "nuevo.vecino@comunisafe.cl"
    Cuando envío una solicitud de registro con correo "nuevo.vecino@comunisafe.cl", nombre "Ana Torres" y contraseña "Password123!"
    Entonces la respuesta tiene código de estado 201
    Y el usuario creado tiene rol "citizen" y estado de verificación falso
    Y la cuenta "nuevo.vecino@comunisafe.cl" tiene un código de verificación de 6 dígitos generado en base de datos
    Cuando intento iniciar sesión con "nuevo.vecino@comunisafe.cl" y contraseña "Password123!" antes de verificar
    Entonces la respuesta tiene código de estado 403
    Y el detalle de error contiene "no está verificado"
    Cuando verifico la cuenta "nuevo.vecino@comunisafe.cl" utilizando su código de verificación almacenado
    Entonces la respuesta tiene código de estado 200
    Y el mensaje de respuesta es "Correo electrónico verificado con éxito"
    Y la cuenta "nuevo.vecino@comunisafe.cl" figura verificada en la base de datos

  Escenario: Registro de usuario con prefijo admin asigna rol de administrador
    Dado que no existe una cuenta registrada con el correo "admin.muni@comunisafe.cl"
    Cuando envío una solicitud de registro con correo "admin.muni@comunisafe.cl", nombre "Admin Municipal" y contraseña "AdminPass123!"
    Entonces la respuesta tiene código de estado 201
    Y el usuario creado tiene rol "admin" y estado de verificación falso

  Escenario: Error al registrar un correo electrónico duplicado
    Dado que existe un usuario registrado con correo "duplicado@comunisafe.cl", nombre "Pedro Soto" y contraseña "Password123!"
    Cuando envío una solicitud de registro con correo "duplicado@comunisafe.cl", nombre "Otro Usuario" y contraseña "OtraPass123!"
    Entonces la respuesta tiene código de estado 400
    Y el detalle de error es "El correo electrónico ya está registrado"

  Escenario: Error al verificar cuenta con código incorrecto
    Dado que existe un usuario registrado no verificado con correo "codigo.malo@comunisafe.cl", nombre "Lucía Díaz" y contraseña "Password123!"
    Cuando verifico la cuenta "codigo.malo@comunisafe.cl" con el código "000000"
    Entonces la respuesta tiene código de estado 400
    Y el detalle de error es "Código de verificación incorrecto"
    Y la cuenta "codigo.malo@comunisafe.cl" continúa sin verificarse en la base de datos

  Escenario: Error al verificar una cuenta con correo inexistente
    Cuando verifico la cuenta "noexiste@comunisafe.cl" con el código "123456"
    Entonces la respuesta tiene código de estado 404
    Y el detalle de error es "Usuario no encontrado"

  Escenario: Error de validación al registrar con formato de correo inválido
    Cuando envío una solicitud de registro con correo "correo-invalido", nombre "Usuario Test" y contraseña "Password123!"
    Entonces la respuesta tiene código de estado 422
