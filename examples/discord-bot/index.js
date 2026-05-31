require('dotenv').config();
const { Client, GatewayIntentBits } = require('discord.js');

const client = new Client({
    intents: [
        GatewayIntentBits.Guilds,
        GatewayIntentBits.GuildMessages,
        GatewayIntentBits.MessageContent
    ]
});

client.once('ready', () => {
    console.log(`🤖 Bot successfully started! Logged in as: ${client.user.tag}`);
    console.log(`🚀 Working directory: ${process.cwd()}`);
    console.log('💡 Note: Since this is a bot, it does not create an app.sock file. A 502 error when visiting the domain is normal!');
});

client.on('messageCreate', message => {
    if (message.author.bot) return;

    if (message.content === '!ping') {
        message.reply('Pong! 🏓 My code is running on the server via HestiaCP and PM2!');
    }
});

client.login(process.env.DISCORD_TOKEN);