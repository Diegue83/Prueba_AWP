package com.proyecto.servicios.service;

import com.proyecto.servicios.entity.onboarding.Cliente;
import com.proyecto.servicios.entity.onboarding.Login;
import com.proyecto.servicios.entity.onboarding.SegundoFactor;
import com.proyecto.servicios.exception.ClienteInactivoException;
import com.proyecto.servicios.exception.ContrasenaIncorrectaException;
import com.proyecto.servicios.exception.CorreoNoEncontradoException;
import com.proyecto.servicios.exception.ValidacionException;
import com.proyecto.servicios.mapper.ClienteMapper;
import com.proyecto.servicios.model.GenericResponse;
import com.proyecto.servicios.model.onboarding.LoginRequest;
import com.proyecto.servicios.model.onboarding.LoginResponse;
import com.proyecto.servicios.repositorys.onboarding.ClienteRepository;
import com.proyecto.servicios.repositorys.onboarding.LoginRepository;
import com.proyecto.servicios.repositorys.onboarding.SegundoFactorRepository;
import com.proyecto.servicios.service.impl.LoginServiceImpl;
import com.proyecto.servicios.security.TokenService;
import com.proyecto.servicios.validation.ClienteValidador;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.time.LocalDate;
import java.util.Optional;

import static com.proyecto.servicios.service.DatosDePrueba.CONTRASENA;
import static com.proyecto.servicios.service.DatosDePrueba.CORREO;
import static com.proyecto.servicios.service.DatosDePrueba.NUMERO_CUENTA;
import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class LoginServiceImplTest {

    @Mock
    private ClienteRepository clienteRepository;
    @Mock
    private LoginRepository loginRepository;
    @Mock
    private TokenService tokenService;
    @Mock
    private SegundoFactorRepository segundoFactorRepository;

    private final PasswordEncoder passwordEncoder = new BCryptPasswordEncoder(4);
    private LoginServiceImpl servicio;

    @BeforeEach
    void preparar() {
        servicio = new LoginServiceImpl(clienteRepository, loginRepository, new ClienteMapper(), new ClienteValidador(),
                passwordEncoder, tokenService, segundoFactorRepository);
    }

    @Test
    void inicioDeSesionCorrecto() {
        when(clienteRepository.buscarPorCorreo(CORREO)).thenReturn(Optional.of(clienteRegistrado()));

        GenericResponse envelope = servicio.iniciarSesion(solicitud("Zayda@Correo.com", CONTRASENA));
        LoginResponse respuesta = (LoginResponse) envelope.getDatos();

        assertThat(envelope.getCodigo()).isZero();
        assertThat(respuesta.getCorreo()).isEqualTo(CORREO);
        assertThat(respuesta.getNombreCompleto()).isEqualTo("Zayda Vargas Vargas");
        assertThat(respuesta.getNumeroCuenta()).isEqualTo(NUMERO_CUENTA);
        assertThat(respuesta.getUltimoAcceso()).isEqualTo(LocalDate.now());
        assertThat(respuesta.isSegundoFactorActivo()).isFalse();
        verify(loginRepository).save(any(Login.class));
    }

    @Test
    void inicioDeSesionIndicaSegundoFactorActivo() {
        when(clienteRepository.buscarPorCorreo(CORREO)).thenReturn(Optional.of(clienteRegistrado()));
        SegundoFactor factor = org.mockito.Mockito.mock(SegundoFactor.class);
        when(factor.isActivo()).thenReturn(true);
        when(segundoFactorRepository.findById(any())).thenReturn(Optional.of(factor));

        GenericResponse envelope = servicio.iniciarSesion(solicitud(CORREO, CONTRASENA));
        LoginResponse respuesta = (LoginResponse) envelope.getDatos();

        assertThat(respuesta.isSegundoFactorActivo()).isTrue();
    }

    @Test
    void correoNoEncontrado() {
        when(clienteRepository.buscarPorCorreo("nadie@correo.com")).thenReturn(Optional.empty());

        assertThatThrownBy(() -> servicio.iniciarSesion(solicitud("nadie@correo.com", CONTRASENA)))
                .isInstanceOf(CorreoNoEncontradoException.class);
    }

    @Test
    void contrasenaErronea() {
        when(clienteRepository.buscarPorCorreo(CORREO)).thenReturn(Optional.of(clienteRegistrado()));

        assertThatThrownBy(() -> servicio.iniciarSesion(solicitud(CORREO, "Otra12345")))
                .isInstanceOf(ContrasenaIncorrectaException.class);
    }

    @Test
    void clienteDadoDeBajaNoPuedeIniciarSesion() {
        Cliente inactivo = clienteRegistrado();
        inactivo.darDeBaja();
        when(clienteRepository.buscarPorCorreo(CORREO)).thenReturn(Optional.of(inactivo));

        assertThatThrownBy(() -> servicio.iniciarSesion(solicitud(CORREO, CONTRASENA)))
                .isInstanceOf(ClienteInactivoException.class);
    }

    @Test
    void datosMalFormadosNoLleganALaBaseDeDatos() {
        assertThatThrownBy(() -> servicio.iniciarSesion(solicitud("sin-arroba", CONTRASENA)))
                .isInstanceOf(ValidacionException.class);
        assertThatThrownBy(() -> servicio.iniciarSesion(solicitud(CORREO, "")))
                .isInstanceOf(ValidacionException.class);
        assertThatThrownBy(() -> servicio.iniciarSesion(solicitud(null, null)))
                .isInstanceOf(ValidacionException.class);
        verify(clienteRepository, never()).buscarPorCorreo(any());
    }

    private Cliente clienteRegistrado() {
        return DatosDePrueba.clienteExistente(passwordEncoder.encode(CONTRASENA));
    }

    private LoginRequest solicitud(String correo, String contrasena) {
        LoginRequest solicitud = new LoginRequest();
        solicitud.setCorreo(correo);
        solicitud.setContrasena(contrasena);
        return solicitud;
    }
}
