// Pruebas de seguridad de las reglas de Cloud Firestore.
// Se ejecutan contra el emulador local (proyecto demo): no tocan la base real.
import { readFileSync } from 'node:fs';
import { test, before, after, beforeEach } from 'node:test';
import {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} from '@firebase/rules-unit-testing';
import {
  doc, getDoc, setDoc, updateDoc, deleteDoc, Timestamp,
} from 'firebase/firestore';

const A = 'alumnoA';
const B = 'alumnoB';
let env;

// Datos válidos de ejemplo; cada prueba cambia solo lo que quiere romper
const perfil = (c = {}) => ({
  nombre: 'Javier Audelo', correo: 'a@prueba.com', carrera: 'Sistemas',
  semestre: 8, rol: 'estudiante', ...c,
});
const asignatura = (c = {}) => ({
  nombre: 'Redes', docente: 'Por asignar', semestre: 8, color: 0xFFEF6C00, ...c,
});
const tarea = (c = {}) => ({
  nombre: 'Practica', descripcion: '', asignaturaId: 'asig1',
  fechaEntrega: Timestamp.fromDate(new Date('2026-12-10T12:00:00')),
  prioridad: 'alta', completada: false, ...c,
});

const dbA = () => env.authenticatedContext(A, { email: 'a@prueba.com' }).firestore();
const dbB = () => env.authenticatedContext(B, { email: 'b@prueba.com' }).firestore();
const dbSinSesion = () => env.unauthenticatedContext().firestore();

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-asistente-academico',
    firestore: {
      rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8'),
      host: '127.0.0.1',
      port: 8080,
    },
  });
});

after(async () => {
  await env.cleanup();
});

// Antes de cada prueba: base limpia con el perfil de A, una asignatura y una tarea
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, `usuarios/${A}`), perfil());
    await setDoc(doc(db, `usuarios/${A}/asignaturas/asig1`), asignatura());
    await setDoc(doc(db, `usuarios/${A}/tareas/tarea1`), tarea());
  });
});

// ---------- Acceso ----------
test('01 Leer mi propio perfil: permitido', async () => {
  await assertSucceeds(getDoc(doc(dbA(), `usuarios/${A}`)));
});
test('02 Leer el perfil de otro usuario: denegado', async () => {
  await assertFails(getDoc(doc(dbB(), `usuarios/${A}`)));
});
test('03 Leer sin iniciar sesión: denegado', async () => {
  await assertFails(getDoc(doc(dbSinSesion(), `usuarios/${A}`)));
});
test('04 Escribir en las asignaturas de otro usuario: denegado', async () => {
  await assertFails(setDoc(doc(dbB(), `usuarios/${A}/asignaturas/x`), asignatura()));
});
test('05 Colección no declarada: denegado', async () => {
  await assertFails(setDoc(doc(dbA(), `usuarios/${A}/otraColeccion/doc1`), { a: 1 }));
});

// ---------- Perfil ----------
test('06 Registro válido como estudiante: permitido', async () => {
  await assertSucceeds(setDoc(doc(dbB(), `usuarios/${B}`), perfil({ correo: 'b@prueba.com' })));
});
test('07 Registrarse como docente: denegado', async () => {
  await assertFails(setDoc(doc(dbB(), `usuarios/${B}`), perfil({ correo: 'b@prueba.com', rol: 'docente' })));
});
test('08 Registrarse con un correo que no es el de su cuenta: denegado', async () => {
  await assertFails(setDoc(doc(dbB(), `usuarios/${B}`), perfil({ correo: 'otro@prueba.com' })));
});
test('09 Cambiarse el rol a docente: denegado', async () => {
  await assertFails(updateDoc(doc(dbA(), `usuarios/${A}`), { rol: 'docente' }));
});
test('10 Editar la carrera del perfil: permitido', async () => {
  await assertSucceeds(updateDoc(doc(dbA(), `usuarios/${A}`), { carrera: 'Software' }));
});
test('11 Borrar el perfil: denegado', async () => {
  await assertFails(deleteDoc(doc(dbA(), `usuarios/${A}`)));
});

// ---------- Asignaturas ----------
test('12 Crear una asignatura válida: permitido', async () => {
  await assertSucceeds(setDoc(doc(dbA(), `usuarios/${A}/asignaturas/nueva`), asignatura()));
});
test('13 Asignatura con semestre 12: denegado', async () => {
  await assertFails(setDoc(doc(dbA(), `usuarios/${A}/asignaturas/nueva`), asignatura({ semestre: 12 })));
});
test('14 Asignatura con un campo extra: denegado', async () => {
  await assertFails(setDoc(doc(dbA(), `usuarios/${A}/asignaturas/nueva`), asignatura({ creditos: 8 })));
});
test('15 Asignatura con nombre de 2 letras: denegado', async () => {
  await assertFails(setDoc(doc(dbA(), `usuarios/${A}/asignaturas/nueva`), asignatura({ nombre: 'IA' })));
});
test('16 Asignatura sin color: denegado', async () => {
  const { color, ...sinColor } = asignatura();
  await assertFails(setDoc(doc(dbA(), `usuarios/${A}/asignaturas/nueva`), sinColor));
});

// ---------- Tareas ----------
test('17 Crear una tarea válida: permitido', async () => {
  await assertSucceeds(setDoc(doc(dbA(), `usuarios/${A}/tareas/nueva`), tarea()));
});
test('18 Tarea con prioridad "urgente": denegado', async () => {
  await assertFails(setDoc(doc(dbA(), `usuarios/${A}/tareas/nueva`), tarea({ prioridad: 'urgente' })));
});
test('19 Tarea de una asignatura que no existe: denegado', async () => {
  await assertFails(setDoc(doc(dbA(), `usuarios/${A}/tareas/nueva`), tarea({ asignaturaId: 'noExiste' })));
});
test('20 Tarea con la fecha como texto: denegado', async () => {
  await assertFails(setDoc(doc(dbA(), `usuarios/${A}/tareas/nueva`), tarea({ fechaEntrega: '2026-12-10' })));
});
test('21 Marcar una tarea como completada: permitido', async () => {
  await assertSucceeds(updateDoc(doc(dbA(), `usuarios/${A}/tareas/tarea1`), { completada: true }));
});
test('22 Borrar mi tarea (CP12): permitido', async () => {
  await assertSucceeds(deleteDoc(doc(dbA(), `usuarios/${A}/tareas/tarea1`)));
});