let settings = padly.settings;

padly.register({
  onSettings(next) {
    settings = next;
  },
  actions: {
    roll() {
      const number = 1 + Math.floor(Math.random() * settings.sides);
      padly.setState("roll", { title: String(number) });
      return { ok: true };
    },
  },
});
