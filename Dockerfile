# --- Stage 1: Build the React Frontend (Node 22 Slim) ---
FROM node:22-slim AS frontend-build
WORKDIR /app/frontend
COPY ClientApp/package*.json ./
RUN npm install
COPY ClientApp/ ./
RUN npm run build

# --- Stage 2: Build the .NET 10 Backend ---
FROM mcr.microsoft.com/dotnet/sdk:10.0 AS backend-build
WORKDIR /app-build
COPY ["AnotherTwitchApp.csproj", "./"]
RUN dotnet restore "AnotherTwitchApp.csproj"
COPY . .
RUN dotnet build "AnotherTwitchApp.csproj" -c Release -o /app/build

# --- Stage 3: Publish the .NET Application ---
FROM backend-build AS publish
RUN dotnet publish "AnotherTwitchApp.csproj" -c Release -o /app/publish /p:UseAppHost=false /p:PublishRunWebPack=false

# --- Stage 4: Assemble Final Runtime Image (.NET 10) ---
FROM mcr.microsoft.com/dotnet/aspnet:10.0 AS final
WORKDIR /app
COPY --from=publish /app/publish .

# Copies Create React App's /build output into ASP.NET's wwwroot
COPY --from=frontend-build /app/frontend/build ./wwwroot

ENV ASPNETCORE_URLS=http://+:10000
EXPOSE 10000
ENTRYPOINT ["dotnet", "AnotherTwitchApp.dll"]
