# 🚀 GitHub File Manager v2.0

A powerful macOS application for managing GitHub repositories with AI-powered features, built with SwiftUI and following Nielsen Norman Group (NN/g) design principles.

![GitHub File Manager](https://img.shields.io/badge/Platform-macOS-blue)
![Swift](https://img.shields.io/badge/Swift-5.7+-orange)
![SwiftUI](https://img.shields.io/badge/UI-SwiftUI-green)

## ✨ Features

### 🔐 **Complete Automatic Setup**
- **One-Click GitHub Setup**: Automatically opens GitHub token creation with pre-filled permissions
- **Smart Token Detection**: Auto-detects and configures GitHub tokens from clipboard
- **Instant Repository Access**: Automatically fetches and displays all your repositories

### 🤖 **AI-Powered Assistant**
- **Movable AI Panel**: Drag the AI assistant anywhere on your screen
- **Code Analysis**: AI-powered syntax checking and code review
- **Project Insights**: Get health scores and recommendations for your projects
- **Multiple AI Models**: Support for OpenAI, Claude Code CLI, Codex CLI, and Gemini CLI

### 📁 **Advanced Repository Management**
- **File Browser**: Browse, edit, and manage repository files directly
- **Team Collaboration**: Invite collaborators with specific permissions
- **Project Upload**: Upload local projects to GitHub with one click
- **Status Tracking**: Monitor project health and development progress

### 🎨 **Premium Design**
- **Black Glass Theme**: Beautiful glass morphism design with black background
- **NN/g Compliant**: Follows Nielsen Norman Group usability heuristics
- **Responsive UI**: Optimized for all screen sizes
- **Smooth Animations**: Professional transitions and visual feedback

## 🚀 Quick Start

### Prerequisites
- macOS 12.0 or later
- Xcode 14.0 or later (for building from source)
- GitHub account

### Installation

#### Option 1: Use Pre-built App
1. Download the latest release from the [Releases](../../releases) page
2. Unzip and drag to Applications folder
3. Launch GitHub File Manager

#### Option 2: Build from Source
```bash
git clone https://github.com/your-username/GitHubFileManager.git
cd GitHubFileManager
swift build --configuration release
```

### Initial Setup

1. **Launch the app** - Open GitHub File Manager
2. **Click "Complete Setup Automatically"** - One button does everything
3. **Follow GitHub prompts** - Set token expiration and generate
4. **Copy the token** - App auto-detects and configures it
5. **Done!** - Start managing your repositories

## 🛠 Configuration

### GitHub Token Setup
The app requires a GitHub Personal Access Token with these permissions:
- `repo` - Full repository access
- `user:email` - Access to user email
- `read:user` - Read user profile
- `read:org` - Read organization membership
- `admin:repo_hook` - Repository webhook management

### AI Configuration
Configure AI services in Settings:
- **OpenAI API Key**: For code analysis and insights
- **Claude Code CLI**: Advanced code assistance
- **Codex CLI**: AI-powered code completion
- **Gemini CLI**: Google's AI code analysis

## 📖 Usage

### Repository Management
- **Browse Repositories**: View all your repos with search and sorting
- **File Operations**: Edit, create, and manage files directly
- **Collaboration**: Invite team members with role-based permissions
- **Project Upload**: Upload local projects to GitHub

### AI Features
- **Code Analysis**: Select files and get AI-powered insights
- **Health Monitoring**: Track project health scores and get recommendations
- **Smart Suggestions**: Receive improvement suggestions based on code analysis

### Movable AI Assistant
- **Drag to Move**: Click and drag the AI panel to any screen position
- **Minimize**: Click the minimize button to reduce to header bar
- **Chat Interface**: Ask questions about your projects
- **Analysis View**: Get detailed project reports
- **Suggestions**: Receive actionable improvement recommendations

## 🏗 Architecture

### Core Technologies
- **SwiftUI**: Modern declarative UI framework
- **Swift Package Manager**: Dependency management
- **GitHub API v3**: Repository and user data access
- **NSWorkspace**: System integration for external tools

### Design Patterns
- **MVVM**: Model-View-ViewModel architecture
- **State Management**: Centralized app state with @EnvironmentObject
- **Service Layer**: Separated business logic and API calls
- **NN/g Principles**: User-centered design with clear feedback

### Security
- **Token Storage**: Secure storage using UserDefaults (configurable)
- **API Validation**: Input validation and error handling
- **No Hardcoded Secrets**: All sensitive data loaded from environment

## 🤝 Contributing

We welcome contributions! Please see our [Contributing Guidelines](CONTRIBUTING.md) for details.

### Development Setup
1. Fork the repository
2. Create a feature branch: `git checkout -b feature/amazing-feature`
3. Make your changes following our coding standards
4. Test thoroughly on macOS
5. Submit a pull request

### Code Style
- Follow Swift API Design Guidelines
- Use SwiftUI best practices
- Maintain NN/g usability principles
- Add comprehensive comments for complex logic

## 📋 Roadmap

### Version 2.1 (Coming Soon)
- [ ] Real-time collaboration features
- [ ] Advanced project analytics
- [ ] Custom AI model integration
- [ ] Export capabilities (PDF reports, etc.)

### Version 2.2 (Planned)
- [ ] Git operations (commit, push, pull)
- [ ] Code review workflows
- [ ] Team management dashboard
- [ ] Integration with popular IDEs

## 🐛 Known Issues

- AI assistant position resets on app restart (will be saved in v2.1)
- Large repositories may take time to load (optimization in progress)
- Some GitHub Enterprise features not yet supported

## 📞 Support

- **Issues**: Report bugs or request features on [GitHub Issues](../../issues)
- **Discussions**: Join community discussions in [GitHub Discussions](../../discussions)
- **Documentation**: Full docs available in the [Wiki](../../wiki)

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- **Nielsen Norman Group**: For usability heuristics and design principles
- **GitHub API**: For comprehensive repository access
- **OpenAI**: For AI-powered code analysis capabilities
- **SwiftUI Community**: For continuous inspiration and best practices

## 📊 Project Stats

- **Lines of Code**: ~15,000
- **Files**: 20+ Swift files
- **Features**: 25+ major features
- **Design System**: Complete NN/g compliant system
- **AI Integration**: 4 different AI services
- **Testing**: Comprehensive manual testing on macOS 12-14

---

**Built with ❤️ for the GitHub community**

*GitHub File Manager v2.0 - Simplifying repository management with AI-powered insights*